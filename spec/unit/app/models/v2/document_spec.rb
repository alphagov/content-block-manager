RSpec.describe V2::Document, type: :model do
  let(:v2_edition_with_details) do
    Class.new(V2::Edition) do
      def self.name
        "V2::FooEdition"
      end

      def lead_organisation_id
        SecureRandom.uuid
      end
    end
  end

  let(:creator) { create(:user) }

  it { is_expected.to have_many(:editions).class_name("V2::Edition").with_foreign_key(:v2_document_id).dependent(:destroy).inverse_of(:document) }
  it { is_expected.to have_many(:time_period_editions).class_name("V2::TimePeriodEdition").with_foreign_key(:v2_document_id).dependent(:destroy).inverse_of(:document) }
  it { is_expected.to have_many(:domain_events).class_name("V2::DomainEvent").with_foreign_key(:v2_document_id).inverse_of(:document) }
  it { is_expected.to have_one(:most_recent_edition).with_foreign_key(:v2_document_id).class_name("V2::Edition") }
  it { is_expected.to have_one(:latest_published_edition).with_foreign_key(:v2_document_id).class_name("V2::TimePeriodEdition") }

  describe "associations" do
    describe "#editions" do
      it "returns editions in the order they were created, oldest first" do
        document = create(:v2_document, block_type: "time_period")

        middle_edition = create(:v2_time_period_edition, document:, created_at: 2.days.ago)
        newest_edition = create(:v2_time_period_edition, document:, created_at: 1.day.ago)
        oldest_edition = create(:v2_time_period_edition, document:, created_at: 3.days.ago)

        expect(document.editions).to eq([oldest_edition, middle_edition, newest_edition])
      end
    end

    describe "#time_period_editions" do
      it "builds a TimePeriodEdition with the correct type" do
        document = build(:v2_document, block_type: "time_period")
        edition = document.time_period_editions.build(title: "Test")

        expect(edition).to be_a(V2::TimePeriodEdition)
        expect(edition.type).to eq("V2::TimePeriodEdition")
      end

      it "only returns TimePeriodEdition instances" do
        document = create(:v2_document, block_type: "time_period")
        time_period = create(:v2_time_period_edition, document: document, creator:)
        other = v2_edition_with_details.new(document: document, title: "Foo Edition", creator:).save!

        expect(document.editions.count).to eq(2)
        expect(document.time_period_editions.count).to eq(1)
        expect(document.time_period_editions.first).to eq(time_period)
        expect(document.time_period_editions).not_to include(other)
      end
    end

    describe "#most_recent_edition" do
      it "returns the most recently created edition" do
        document = create(:v2_document, block_type: "time_period")

        _older_edition = create(:v2_time_period_edition, document: document, created_at: 2.days.ago)
        newer_edition = create(:v2_time_period_edition, document: document, created_at: 1.day.ago)
        _oldest_edition = create(:v2_time_period_edition, document: document, created_at: 3.days.ago)

        expect(document.most_recent_edition).to eq(newer_edition)
      end

      it "returns nil when there are no editions" do
        document = create(:v2_document, block_type: "time_period")

        expect(document.most_recent_edition).to be_nil
      end
    end

    describe "#latest_published_edition" do
      it "returns the most recently published edition" do
        document = create(:v2_document, block_type: "time_period")

        _draft_edition = create(:v2_time_period_edition, document: document, state: "draft", created_at: 1.day.ago)
        published_edition = create(:v2_time_period_edition, document: document, state: "published", created_at: 3.days.ago)
        _older_published_edition = create(:v2_time_period_edition, document: document, state: "published", created_at: 4.days.ago)

        expect(document.latest_published_edition).to eq(published_edition)
      end

      it "returns nil when there are no editions" do
        document = create(:v2_document, block_type: "time_period")

        expect(document.latest_published_edition).to be_nil
      end
    end
  end

  describe "protection of pre-existing v1 content_id_aliases" do
    context "when a given content_id_alias is in use in the original 'v1' namespace" do
      let!(:v1_document) { create(:document, sluggable_string: "Shared Title") }

      it "has the expected v1 content_id_alias" do
        expect(v1_document.content_id_alias).to eq("shared-title")
      end

      context "and a new v2 block is created with a first edition title which slugs to the same alias (as via the UI)" do
        let(:v2_document) { V2::Document.new(block_type: "time_period") }
        let(:edition) do
          V2::TimePeriodEdition.new(
            title: "Shared Title",
            creator: create(:user),
            lead_organisation_id: "bcd239a4-68bd-402a-963f-b8647a4c8e46",
            document: v2_document,
          )
        end

        context "and the new v2 block also has the matching content_id from v1" do
          before { v2_document.content_id = v1_document.content_id }

          it "is saved with the v1 content_id_alias, as this must be the migrated v2 successor block" do
            edition.save!(context: :editing_title)
            expect(v2_document.reload.content_id_alias).to eq("shared-title")
            expect(v2_document.embed_code).to eq("{{embed:content_block_time_period:shared-title}}")
          end
        end

        context "and the new v2 block has a different content_id from v1" do
          it "is NOT saved, as the slugged title clashes with the pre-existing v1 alias" do
            expect(edition.save(context: :editing_title)).to be(false)
            expect(v2_document).not_to be_persisted
            expect(edition.errors[:title]).to include(a_string_including("Try using a different block title"))
          end
        end
      end

      context "and a new block is built with the same content_id_alias set manually in the new v2 namespace" do
        let(:v2_document) { build(:v2_document, content_id_alias: v1_document.content_id_alias) }

        context "and the new v2 block also has the matching content_id from v1" do
          before do
            v2_document.content_id = v1_document.content_id
          end

          it "will be valid, as this v2 block must be the migrated v2 successor block" do
            expect(v2_document).to be_valid
          end
        end

        context "and the new v2 block has a different content_id from v1" do
          before do
            v2_document.content_id = SecureRandom.uuid
          end

          it "will NOT be valid, as this v2 block's content_id_alias clashes with a pre-existing use" do
            expect(v2_document).not_to be_valid
            expect(v2_document.errors.messages[:base]).to include(a_string_including("Try using a different block title"))
          end
        end
      end
    end
  end

  describe "sluggable_string and content_id_alias (set by the first edition's title)" do
    let(:user) { create(:user) }
    let(:organisation_id) { "bcd239a4-68bd-402a-963f-b8647a4c8e46" }

    let(:document_1) do
      V2::TimePeriodEdition.new(
        title: "First Edition Title",
        creator: user,
        lead_organisation_id: organisation_id,
        document: V2::Document.new(block_type: "time_period"),
      ).tap(&:save!)
       .document
    end

    it "uses the first edition's title to set both properties" do
      aggregate_failures do
        expect(document_1.sluggable_string).to eq("First Edition Title")
        expect(document_1.content_id_alias).to eq("first-edition-title")
      end
    end

    context "when saved with the 'editing_title' context, as by the controller" do
      let(:document) { V2::Document.new(block_type: "time_period") }

      before do
        V2::TimePeriodEdition.new(
          title: "First Edition Title",
          creator: user,
          lead_organisation_id: organisation_id,
          document:,
        ).save!(context: :editing_title)
      end

      it "sets the content_id_alias and embed_code from the title" do
        document.reload

        aggregate_failures do
          expect(document.content_id_alias).to eq("first-edition-title")
          expect(document.embed_code).to eq("{{embed:content_block_time_period:first-edition-title}}")
        end
      end
    end

    context "when a first edition reuses a title previously used in a first edition" do
      before { document_1 }

      let(:document_2) do
        V2::Edition.new(
          title: "First Edition Title",
          creator: user,
          lead_organisation_id: organisation_id,
          document: V2::Document.new(block_type: "time_period"),
        ).tap(&:save!)
         .document
      end

      it "reuses the edition's title in the sluggable_string" do
        expect(document_2.sluggable_string).to eq("First Edition Title")
      end

      it "sets a unique version of the content_id_alias" do
        expect(document_2.content_id_alias).to eq("first-edition-title--2")
      end
    end
  end

  describe "generation of a unique content_id_alias from the sluggable_string" do
    def create_v2_document_with_alias(content_id_alias)
      create(:v2_document, content_id_alias:)
    end

    def content_id_alias_for(sluggable_string)
      described_class.new(sluggable_string:, block_type: "time_period")
        .tap(&:valid?)
        .content_id_alias
    end

    it "lowercases and hyphenates the sluggable_string" do
      expect(content_id_alias_for("Current Tax Year")).to eq("current-tax-year")
    end

    it "removes punctuation (including '&') and transliterates accented characters" do
      expect(content_id_alias_for("Café: rates & allowances!")).to eq("cafe-rates-allowances")
    end

    it "truncates the content_id_alias to 150 characters" do
      expect(content_id_alias_for("a" * 200).length).to eq(150)
    end

    it "does not set a content_id_alias or embed_code when the sluggable_string is blank" do
      document = described_class.new(sluggable_string: "", block_type: "time_period").tap(&:valid?)

      expect(document.content_id_alias).to be_nil
      expect(document.embed_code).to be_nil
    end

    it "does not set a content_id_alias or embed_code when the sluggable_string has no usable characters" do
      document = described_class.new(sluggable_string: "!!!", block_type: "time_period").tap(&:valid?)

      expect(document.content_id_alias).to be_nil
      expect(document.embed_code).to be_nil
    end

    it "sets the content_id_alias and embed_code even when saving without validation" do
      document = described_class.new(sluggable_string: "My Title", block_type: "time_period")
      document.save!(validate: false)

      expect(document.content_id_alias).to eq("my-title")
      expect(document.embed_code).to eq("{{embed:content_block_time_period:my-title}}")
    end

    it "does not replace a content_id_alias which has already been set" do
      document = described_class.new(
        sluggable_string: "Current Tax Year",
        content_id_alias: "a-preset-alias",
        block_type: "time_period",
      )
      document.valid?

      expect(document.content_id_alias).to eq("a-preset-alias")
    end

    context "when no other v2 document uses the content_id_alias" do
      it "uses the content_id_alias without a suffix" do
        expect(content_id_alias_for("My Title")).to eq("my-title")
      end
    end

    context "when the content_id_alias is already used" do
      before { create_v2_document_with_alias("my-title") }

      it "adds the suffix '--2', treating the original as the first in the sequence" do
        expect(content_id_alias_for("My Title")).to eq("my-title--2")
      end
    end

    context "when the content_id_alias and its '--2' version are already used" do
      before do
        create_v2_document_with_alias("my-title")
        create_v2_document_with_alias("my-title--2")
      end

      it "adds the suffix '--3'" do
        expect(content_id_alias_for("My Title")).to eq("my-title--3")
      end
    end

    context "when there are gaps in the sequence (e.g. some suffixed aliases were never used)" do
      before do
        create_v2_document_with_alias("my-title")
        create_v2_document_with_alias("my-title--5")
      end

      it "adds a suffix one higher than the highest in use, rather than filling the gap" do
        expect(content_id_alias_for("My Title")).to eq("my-title--6")
      end
    end

    context "when the same title is used many times" do
      it "keeps counting upwards, comparing the suffixes as numbers rather than text" do
        content_id_aliases = 12.times.map do
          create(:v2_document, sluggable_string: "Some news").content_id_alias
        end

        expect(content_id_aliases).to eq(%w[
          some-news
          some-news--2
          some-news--3
          some-news--4
          some-news--5
          some-news--6
          some-news--7
          some-news--8
          some-news--9
          some-news--10
          some-news--11
          some-news--12
        ])
      end
    end

    context "when the content_id_alias ends in a number" do
      before { create_v2_document_with_alias("peugeot-206") }

      it "adds the suffix after that number" do
        expect(content_id_alias_for("Peugeot 206")).to eq("peugeot-206--2")
      end
    end

    context "when the content_id_alias begins with a number" do
      before { create_v2_document_with_alias("2010-to-2015-records") }

      it "adds the suffix as normal" do
        expect(content_id_alias_for("2010 to 2015 Records")).to eq("2010-to-2015-records--2")
      end
    end

    context "when only a suffixed version is in use (e.g. the original document was deleted)" do
      before { create_v2_document_with_alias("my-title--2") }

      it "uses the content_id_alias without a suffix, as it is available" do
        expect(content_id_alias_for("My Title")).to eq("my-title")
      end
    end

    context "when other content_id_aliases only begin with the same text" do
      before do
        create_v2_document_with_alias("my-title")
        create_v2_document_with_alias("my-title-extended--9")
        create_v2_document_with_alias("my-title--draft")
      end

      it "ignores them when choosing the next suffix" do
        expect(content_id_alias_for("My Title")).to eq("my-title--2")
      end
    end

    context "when another content_id_alias differs only by the character in place of an underscore" do
      before do
        create_v2_document_with_alias("my_title")
        create_v2_document_with_alias("myXtitle--7")
      end

      it "is not treated as part of the sequence" do
        expect(content_id_alias_for("my_title")).to eq("my_title--2")
      end
    end

    context "when the content_id_alias is only used in the v1 namespace" do
      before { create(:document, sluggable_string: "My Title") }

      it "is not considered when choosing the suffix (see v1 protection above)" do
        expect(content_id_alias_for("My Title")).to eq("my-title")
      end
    end
  end

  describe "callbacks" do
    describe "generate_content_id" do
      it "generates a UUID for content_id before validation on create" do
        document = described_class.new(
          sluggable_string: "test-block",
          block_type: "time_period",
        )
        expect(document.content_id).to be_nil
        document.valid?
        expect(document.content_id).to be_present
        uuid_pattern = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-/
        expect(document.content_id)
          .to match(/#{uuid_pattern}[0-9a-f]{4}-[0-9a-f]{12}\z/)
      end

      it "does not override an existing content_id" do
        custom_uuid = SecureRandom.uuid
        document = described_class.new(
          content_id: custom_uuid,
          sluggable_string: "test-block",
          block_type: "time_period",
        )
        document.valid?
        expect(document.content_id).to eq(custom_uuid)
      end
    end

    describe "generate_embed_code" do
      it "generates embed_code after validation on create using content_id_alias" do
        document = described_class.new(
          sluggable_string: "test-block",
          block_type: "time_period",
        )
        expect(document.embed_code).to be_nil
        document.valid?
        expect(document.embed_code).to be_present
        expect(document.embed_code).to eq("{{embed:content_block_time_period:test-block}}")
      end
    end
  end

  describe ".by_most_recently_created_edition" do
    it "orders documents so the document with the most recently created edition appears first" do
      older_document_with_newer_edition = create(:v2_document, created_at: 4.days.ago)
      create(:v2_time_period_edition, document: older_document_with_newer_edition, created_at: 4.days.ago)
      create(:v2_time_period_edition, document: older_document_with_newer_edition, created_at: 1.day.ago)

      newer_document_with_older_edition = create(:v2_document, created_at: 3.days.ago)
      create(:v2_time_period_edition, document: newer_document_with_older_edition, created_at: 3.days.ago)
      create(:v2_time_period_edition, document: newer_document_with_older_edition, created_at: 2.days.ago)

      expect(described_class.by_most_recently_created_edition).to eq([older_document_with_newer_edition, newer_document_with_older_edition])
    end
  end

  describe ".where_block_type" do
    subject(:scope) { described_class.where_block_type(filter) }

    let!(:time_period_doc) { create(:v2_document, block_type: :time_period) }

    context "when filtering with matching criteria" do
      context "with a string key" do
        let(:filter) { "time_period" }

        it "returns matching documents" do
          expect(scope).to contain_exactly(time_period_doc)
        end
      end

      context "with an array of values" do
        let(:filter) { %w[time_period non_matching_type] }

        it "filters accurately by the array contents" do
          expect(scope).to contain_exactly(time_period_doc)
        end
      end
    end

    context "when filtering with non-matching criteria" do
      let(:filter) { "non_matching_type" }

      it "returns an empty array" do
        expect(scope).to eq([])
      end
    end

    context "when argument is blank" do
      [nil, "", []].each do |blank_value|
        context "when filter is #{blank_value.inspect}" do
          let(:filter) { blank_value }

          it "returns all records as an ActiveRecord relation" do
            expect(scope).to contain_exactly(time_period_doc)
            expect(scope).to be_a(ActiveRecord::Relation)
          end
        end
      end
    end
  end

  describe ".where_lead_organisation" do
    subject(:scope) { described_class.where_lead_organisation(org_id) }

    let(:target_org_id) { SecureRandom.uuid }
    let(:other_org_id) { SecureRandom.uuid }

    let!(:matching_doc) { create(:v2_document) }
    let!(:non_matching_doc) { create(:v2_document) }

    before do
      create(:v2_time_period_edition, document: matching_doc, lead_organisation_id: target_org_id)
      create(:v2_time_period_edition, document: non_matching_doc, lead_organisation_id: other_org_id)
    end

    context "when a single matching org_id is provided" do
      let(:org_id) { target_org_id }

      it "returns documents with editions belonging to that organisation" do
        expect(scope).to contain_exactly(matching_doc)
      end
    end

    context "when a document has multiple editions" do
      let(:org_id) { target_org_id }

      before do
        create(:v2_time_period_edition, document: matching_doc, lead_organisation_id: target_org_id)
      end

      it "returns a single document" do
        expect(scope).to contain_exactly(matching_doc)
      end
    end

    context "when an array of org_ids is provided" do
      let(:org_id) { [target_org_id, other_org_id] }

      it "returns documents matching any of the organisation IDs" do
        expect(scope).to contain_exactly(matching_doc, non_matching_doc)
      end
    end

    context "when org_id does not match any edition" do
      let(:org_id) { SecureRandom.uuid }

      it "returns an empty array" do
        expect(scope).to eq([])
      end
    end

    context "when org_id is blank" do
      [nil, "", []].each do |blank_value|
        context "when argument is #{blank_value.inspect}" do
          let(:org_id) { blank_value }

          it "returns all records as an ActiveRecord relation" do
            expect(scope).to contain_exactly(matching_doc, non_matching_doc)
            expect(scope).to be_a(ActiveRecord::Relation)
          end
        end
      end
    end
  end

  describe "date filtering scopes" do
    let(:reference_time) { Time.zone.parse("2026-06-15") }

    let!(:old_doc) { create(:v2_document) }
    let!(:new_doc) { create(:v2_document) }
    let!(:mid_doc) { create(:v2_document) }

    before do
      old_doc.update_column(:updated_at, Time.zone.parse("2026-06-10"))
      mid_doc.update_column(:updated_at, reference_time)
      new_doc.update_column(:updated_at, Time.zone.parse("2026-06-20"))
    end

    describe ".where_last_updated_after" do
      subject(:scope) { described_class.where_last_updated_after(target_date) }

      context "when a valid date is provided" do
        let(:target_date) { reference_time }

        it "returns records updated on or after the given date" do
          expect(scope).to contain_exactly(mid_doc, new_doc)
        end
      end

      context "when string or Time object formats are passed" do
        let(:target_date) { "2026-06-20" }

        it "parses and filters correctly" do
          expect(scope).to contain_exactly(new_doc)
        end
      end

      context "when argument is blank" do
        [nil, ""].each do |blank_value|
          context "when argument is #{blank_value.inspect}" do
            let(:target_date) { blank_value }

            it "returns all records as an ActiveRecord relation" do
              expect(scope).to contain_exactly(old_doc, mid_doc, new_doc)
              expect(scope).to be_a(ActiveRecord::Relation)
            end
          end
        end
      end
    end

    describe ".where_last_updated_before" do
      subject(:scope) { described_class.where_last_updated_before(target_date) }

      context "when a valid date is provided" do
        let(:target_date) { reference_time }

        it "returns records updated on or before the given date" do
          expect(scope).to contain_exactly(old_doc, mid_doc)
        end
      end

      context "when string or Time object formats are passed" do
        let(:target_date) { "2026-06-10" }

        it "parses and filters correctly" do
          expect(scope).to contain_exactly(old_doc)
        end
      end

      context "when argument is blank" do
        [nil, ""].each do |blank_value|
          context "when argument is #{blank_value.inspect}" do
            let(:target_date) { blank_value }

            it "returns all records as an ActiveRecord relation" do
              expect(scope).to contain_exactly(old_doc, mid_doc, new_doc)
              expect(scope).to be_a(ActiveRecord::Relation)
            end
          end
        end
      end
    end
  end

  describe "#built_embed_code" do
    it "returns the embed code format using content_id_alias" do
      document = described_class.new(
        sluggable_string: "current-tax-year",
        block_type: "time_period",
      )
      document.valid? # sets content_id_alias
      expect(document.built_embed_code).to eq("{{embed:content_block_time_period:current-tax-year}}")
    end
  end

  describe "#embed_code_for_field" do
    it "returns the embed code format for a specific field using content_id_alias" do
      document = described_class.new(
        sluggable_string: "current-tax-year",
        block_type: "time_period",
      )
      document.valid? # sets content_id_alias
      expect(document.embed_code_for_field("date_range/start/date"))
        .to eq("{{embed:content_block_time_period:current-tax-year/date_range/start/date}}")
    end
  end

  describe "#title" do
    it "returns the title from the most recent edition" do
      document = create(:v2_document, block_type: "time_period")
      create(:v2_time_period_edition, document: document, title: "First Edition", created_at: 1.day.ago, creator:)
      create(:v2_time_period_edition, document: document, title: "Latest Edition", created_at: Time.current, creator:)

      expect(document.title).to eq("Latest Edition")
    end

    it "returns nil when there are no editions" do
      document = create(:v2_document, block_type: "time_period")

      expect(document.title).to be_nil
    end
  end

  describe "#is_new_block?" do
    it "returns true if there is only one edition" do
      document = create(:v2_document, block_type: "time_period")
      create(:v2_time_period_edition, document: document, creator:)

      expect(document.is_new_block?).to be true
    end

    it "returns false if there are multiple editions" do
      document = create(:v2_document, block_type: "time_period")

      expect(document.is_new_block?).to be false

      create(:v2_time_period_edition, document: document, creator:)
      create(:v2_time_period_edition, document: document, creator:)

      expect(document.is_new_block?).to be false
    end
  end
end
