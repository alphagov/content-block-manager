module V2::Document::HasUniqueIdentifiers
  V1_CONTENT_ID_ALIAS_CLASH_MESSAGE = "A content_id_alias from 'v1' can only be used in v2 if " \
    "you are also reusing the block's content_id (i.e. migrating an existing block). " \
    "Try using a different block title.".freeze

  extend ActiveSupport::Concern

  included do
    # Both are needed:
    #   1. before_validation so validations see the identifiers, and
    #   2. before_save for when validation is skipped, e.g. save(validate: false)
    before_validation :assign_identifiers, if: :new_record?
    before_save :assign_identifiers, if: :new_record?

    validate :ensure_v1_content_id_alias_reused_safely, if: :new_record?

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
