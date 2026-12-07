module V2
  class Document < ApplicationRecord
    V1_CONTENT_ID_ALIAS_CLASH_MESSAGE = "A content_id_alias from 'v1' can only be used in v2 if " \
      "you are also reusing the block's content_id (i.e. migrating an existing block). " \
      "Try using a different block title.".freeze
    include V2::Document::Scopes::SearchableByKeyword

    has_many :editions,
             -> { order(created_at: :asc, id: :asc) },
             class_name: "V2::Edition",
             foreign_key: :v2_document_id,
             dependent: :destroy,
             inverse_of: :document

    has_many :time_period_editions,
             -> { where(type: "V2::TimePeriodEdition") },
             class_name: "V2::TimePeriodEdition",
             foreign_key: :v2_document_id,
             dependent: :destroy,
             inverse_of: :document

    has_many :domain_events,
             -> { order(created_at: :desc) },
             class_name: "V2::DomainEvent",
             foreign_key: :v2_document_id,
             inverse_of: :document

    has_one :most_recent_edition,
            -> { most_recent_first },
            foreign_key: :v2_document_id,
            class_name: "V2::Edition"

    has_one :latest_published_edition,
            -> { published.most_recent_first },
            foreign_key: :v2_document_id,
            class_name: "V2::TimePeriodEdition"

    # Both are needed:
    #   1. before_validation so validations see the identifiers, and
    #   2. before_save for when validation is skipped, e.g. save(validate: false)
    before_validation :assign_identifiers, if: :new_record?
    before_save :assign_identifiers, if: :new_record?
    validate :ensure_v1_content_id_alias_reused_safely, if: :new_record?

    enum :block_type, { time_period: "time_period", pension: "pension" }

    scope :by_most_recently_created_edition, lambda {
      latest_edition = V2::Edition
        .select(:created_at)
        .where("v2_editions.v2_document_id = v2_documents.id")
        .order(created_at: :desc)
        .limit(1)

      order(Arel.sql("(#{latest_edition.to_sql}) DESC NULLS LAST"))
    }

    scope :where_block_type, lambda { |types|
      where(block_type: types) if types.present?
    }

    scope :where_lead_organisation, lambda { |org_id|
      return all if org_id.blank?

      matching_editions = V2::Edition
        .select(:v2_document_id)
        .where(lead_organisation_id: org_id)

      where(id: matching_editions)
    }

    scope :where_last_updated_after, lambda { |date|
      where("updated_at >= ?", Time.zone.parse(date.to_s)) if date.present?
    }

    scope :where_last_updated_before, lambda { |date|
      where("updated_at <= ?", Time.zone.parse(date.to_s)) if date.present?
    }

    def title
      most_recent_edition&.title
    end

    def built_embed_code
      "{{embed:content_block_#{block_type}:#{content_id_alias}}}"
    end

    def embed_code_for_field(field_path)
      "{{embed:content_block_#{block_type}:#{content_id_alias}/#{field_path}}}"
    end

    def is_new_block?
      editions.count == 1
    end

    def has_published_edition?
      editions.published.any?
    end

    # A v1 alias may only be reused when migrating that v1 block to v2,
    # i.e. when the content_id matches too.
    def content_id_alias_clashes_with_v1?
      assign_identifiers
      return false if content_id_alias.blank?

      ::Document.where(content_id_alias:).where.not(content_id:).exists?
    end

  private

    # Safe to call repeatedly: existing values are never replaced
    def assign_identifiers
      generate_content_id
      set_content_id_alias_and_embed_code
    end

    def generate_content_id
      self.content_id ||= SecureRandom.uuid
    end

    def set_content_id_alias_and_embed_code
      self.content_id_alias ||= unique_content_id_alias
      self.embed_code = built_embed_code if content_id_alias.present?
    end

    def unique_content_id_alias
      base = sluggable_string.to_s.to_slug.truncate(150).normalize.to_s.parameterize
      return if base.blank?

      existing = content_id_aliases_in_use(base)
      return base unless existing.include?(base)

      "#{base}--#{next_sequence_number(base, existing)}"
    end

    def content_id_aliases_in_use(base)
      self.class
        .where(content_id_alias: base)
        .or(self.class.where("content_id_alias LIKE ?", "#{self.class.sanitize_sql_like(base)}--%"))
        .pluck(:content_id_alias)
    end

    def next_sequence_number(base, existing)
      one_more_than([1, *sequence_numbers_in_use(base, existing)])
    end

    def sequence_numbers_in_use(base, existing)
      suffix_pattern = /\A#{Regexp.escape(base)}--(?<number>\d+)\z/

      existing.filter_map do |content_id_alias|
        match = suffix_pattern.match(content_id_alias)
        Integer(match[:number]) if match
      end
    end

    def one_more_than(numbers)
      numbers.max + 1
    end

    def ensure_v1_content_id_alias_reused_safely
      errors.add(:base, V1_CONTENT_ID_ALIAS_CLASH_MESSAGE) if content_id_alias_clashes_with_v1?
    end
  end
end
