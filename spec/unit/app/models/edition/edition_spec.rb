RSpec.describe Edition, type: :model do
  it { is_expected.to have_many(:domain_events) }

  let(:new_content_id) { SecureRandom.uuid }

  let(:created_at) { Time.zone.local(2000, 12, 31, 23, 59, 59).utc }
  let(:updated_at) { Time.zone.local(2000, 12, 31, 23, 59, 59).utc }
  let(:details) { { "some_field" => "some_content" } }
  let(:title) { "Edition title" }
  let(:creator) { create(:user) }
  let(:organisation) { build(:organisation) }
  let(:internal_change_note) { "My internal change note" }
  let(:change_note) { "My internal change note" }
  let(:major_change) { true }

  let(:edition) do
    Edition.new(
      created_at:,
      updated_at:,
      details:,
      document_attributes: {
        sluggable_string: "Something",
        block_type: "pension",
      },
      creator:,
      lead_organisation_id: organisation.id.to_s,
      title:,
      internal_change_note:,
      change_note:,
      major_change:,
    )
  end

  before do
    allow_any_instance_of(Edition).to receive(:create_random_id).and_return(new_content_id)
    allow(Organisation).to receive(:all).and_return([organisation])
  end

  it "exists with required data" do
    edition.save!
    edition.reload

    aggregate_failures do
      expect(edition.created_at).to eq(created_at)
      expect(edition.updated_at).to eq(updated_at)
      expect(edition.details).to eq(details)
      expect(edition.title).to eq(title)
      expect(edition.internal_change_note).to eq(internal_change_note)
      expect(edition.change_note).to eq(change_note)
      expect(edition.major_change).to eq(major_change)
    end
  end

  it "persists the block type to the document" do
    edition.save!
    edition.reload
    document = edition.document

    expect(edition.block_type).to eq(document.block_type)
  end

  it "persists the content_id to the document" do
    edition.save!
    edition.reload
    document = edition.document

    expect(edition.content_id).to eq(document.content_id)
  end

  it "sets the #embed_code to the document using the 'friendly' form of #sluggable_string" do
    edition.document[:sluggable_string] = "My block name"

    edition.save!
    edition.reload
    edition.document

    expect(edition.document.embed_code).to eq(
      "{{embed:content_block_pension:my-block-name}}",
    )
  end

  it "creates a document" do
    edition.save!
    edition.reload

    aggregate_failures do
      expect(edition.document).not_to be_nil
      expect(edition.document.content_id).to eq(new_content_id)
    end
  end

  it "adds a content id if a document is provided" do
    edition.document = build(:document, :pension, content_id: nil)
    edition.save!
    edition.reload

    aggregate_failures do
      expect(edition.document).not_to be_nil
      expect(edition.document.content_id).to eq(new_content_id)
    end
  end

  it "validates the presence of a document block_type" do
    edition = build(
      :edition,
      created_at:,
      updated_at:,
      details:,
      document_attributes: {
        block_type: nil,
      },
      lead_organisation_id: organisation.id.to_s,
    )

    aggregate_failures do
      expect_model_not_to_be_valid(model: edition)
      expect(edition.errors.messages[:"document.block_type"]).to include("Select a content block")
    end
  end

  {
    pension: "a title",
    contact: "a contact name",
    tax: "a tax name",
    time_period: "a time period name",
  }.each do |block_type, attribute_name|
    context "when the edition is a #{block_type}" do
      it "validates the presence of an edition title with the correct error message" do
        edition = build(
          :edition,
          block_type,
          created_at:,
          updated_at:,
          details:,
          document: build(:document, block_type: block_type),
          lead_organisation_id: organisation.id.to_s,
          title: nil,
        )

        aggregate_failures do
          expect_model_not_to_be_valid(model: edition)
          expect(edition.errors.full_messages).to include("Enter #{attribute_name}")
        end
      end
    end
  end

  describe "change note validation" do
    it "validates the presence of a change note if the change is major" do
      edition.change_note = nil
      edition.major_change = true

      aggregate_failures do
        expect_model_not_to_be_valid(model: edition, context: :change_note)
        expect(edition.errors.full_messages).to include("Enter a change note")
      end
    end

    it "is valid when the change is major and a change note is provided" do
      edition.change_note = "something"
      edition.major_change = true

      expect_model_to_be_valid(model: edition, context: :change_note)
    end

    it "validates the presence of the major_change boolean" do
      edition.major_change = nil

      aggregate_failures do
        expect_model_not_to_be_valid(model: edition, context: :change_note)
        expect(edition.errors.full_messages).to include("Select if users have to know the content has changed")
      end
    end

    it "is valid when the change is minor and a change note is not provided" do
      edition.change_note = nil
      edition.major_change = false

      expect_model_to_be_valid(model: edition, context: :change_note)
    end
  end

  it "adds a creator and first edition author for new records" do
    edition.save!
    edition.reload

    expect(edition.edition_authors.last.user).to eq(edition.creator)
  end

  describe "#creator_id=" do
    it "sets the creator given an ID" do
      user = create(:user)
      edition = build(:edition)
      edition.creator_id = user.id

      expect(user).to eq(edition.creator)
    end
  end

  describe "#creator=" do
    it "raises an exception if called for a persisted record" do
      edition.save!

      expect {
        edition.creator = create(:user)
      }.to raise_error(RuntimeError)
    end
  end

  describe ".current_versions" do
    it "returns current published versions" do
      document = create(:document, :pension)
      published_edition = create(:edition, :pension, :published, document: document)
      additional_published_edition = create(:edition, :pension, :published, document: document)
      draft_edition = create(:edition, :pension, :draft, document: document)

      aggregate_failures do
        expect(Edition.current_versions.to_a).to include(additional_published_edition)
        expect(Edition.current_versions.to_a).to include(published_edition)
        expect(Edition.current_versions.to_a).not_to include(draft_edition)
      end
    end
  end

  describe "#render" do
    let(:rendered_response) { "RENDERED" }
    let(:stub_block) { double("ContentBlockTools::ContentBlock", render: rendered_response) }
    let(:document) { edition.document }
    let(:embed_code) { "embed_code" }

    it "initializes and renders a content block" do
      expect(ContentBlockTools::ContentBlock).to receive(:new)
        .with(
          document_type: "content_block_#{document.block_type}",
          content_id: document.content_id,
          title:,
          details:,
          embed_code:,
        ).and_return(stub_block)

      expect(edition.render(embed_code)).to eq(rendered_response)
    end

    it "uses the document's embed code as default if none is provided" do
      expect(ContentBlockTools::ContentBlock).to receive(:new)
        .with(
          document_type: "content_block_#{document.block_type}",
          content_id: document.content_id,
          title:,
          details:,
          embed_code: document.embed_code,
        ).and_return(stub_block)

      expect(edition.render).to eq(rendered_response)
    end
  end

  describe "#store_sole_object_in_details(object_type, body)" do
    let(:edition) { Edition.new }
    let(:object_body) { { start: { date: "2025-04-05" } } }

    context "when the given key does not exist" do
      before { edition.details = {} }

      it "adds the given body to the details, under the given object_type key" do
        edition.store_sole_object_in_details(:date_range, object_body)

        expect(edition.details.fetch(:date_range)).to eq(object_body)
      end
    end

    context "when the give key DOES already exist" do
      before { edition.details = { date_range: { other: { field_name: "value" } } } }
      it "replaces the given body in the details, under the given object_type key" do
        edition.store_sole_object_in_details(:date_range, object_body)

        expect(edition.details.fetch(:date_range)).to eq(object_body)
      end
    end
  end

  describe "#add_object_to_details" do
    it "adds an object with the correct key to the details hash" do
      edition.add_object_to_details(
        "something",
        { "title" => "My thing", "something" => "else" },
      )

      expect(edition.details["something"]).to eq(
        {
          "my-thing" => {
            "title" => "My thing",
            "something" => "else",
          },
        },
      )
    end

    it "appends to the object if it already exists" do
      edition.details["something"] = {
        "another-thing" => {},
      }

      edition.add_object_to_details(
        "something",
        { "title" => "My thing", "something" => "else" },
      )

      expect(edition.details["something"]).to eq(
        {
          "another-thing" => {},
          "my-thing" => { "title" => "My thing", "something" => "else" },
        },
      )
    end

    context "when an object with the same title already exists" do
      before do
        edition.details["something"] = {
          "my-thing" => {
            "title" => "My thing",
            "something" => "here",
          },
        }
      end

      it "generates a new key" do
        edition.add_object_to_details(
          "something",
          { "title" => "My thing", "something" => "else" },
        )

        expect(edition.details["something"]).to eq(
          {
            "my-thing" => {
              "title" => "My thing",
              "something" => "here",
            },
            "my-thing-1" => {
              "title" => "My thing",
              "something" => "else",
            },
          },
        )
      end

      it "tries again if there is already an existing key" do
        10.times do |i|
          edition.details["something"]["my-thing-#{i}"] = {
            "title" => "My thing",
            "something" => "here",
          }
        end

        edition.add_object_to_details(
          "something",
          { "title" => "My thing", "something" => "else" },
        )

        expected = edition.details["something"].merge(
          { "my-thing-10" => { "title" => "My thing", "something" => "else" } },
        )
        expect(edition.details["something"]).to eq(expected)
      end
    end

    context "when a title is not provided" do
      it "creates a key using the object type" do
        edition.add_object_to_details("something", { "something" => "else" })
        edition.add_object_to_details("something", { "something" => "additional" })

        expect(edition.details["something"]).to eq(
          {
            "something" => { "something" => "else" },
            "something-1" => { "something" => "additional" },
          },
        )
      end
    end

    context "when a title is blank" do
      it "creates a key using the object type" do
        edition.add_object_to_details("something", { "title" => "", "something" => "else" })
        edition.add_object_to_details("something", { "title" => "", "something" => "additional" })

        expect(edition.details["something"]).to eq(
          {
            "something" => { "title" => "", "something" => "else" },
            "something-1" => { "title" => "", "something" => "additional" },
          },
        )
      end
    end

    it "removes deleted items from the array, as well as the `_destroy` markers" do
      edition.add_object_to_details("something", {
        "title" => "A title",
        "array_items" => [
          { "name" => "item 1", "_destroy" => "0" },
          { "name" => "item 2", "_destroy" => "1" },
          { "name" => "item 3", "_destroy" => "0" },
        ],
      })

      expect(edition.details["something"]).to eq(
        {
          "a-title" => {
            "title" => "A title",
            "array_items" => [
              { "name" => "item 1" },
              { "name" => "item 3" },
            ],
          },
        },
      )
    end
  end

  describe "#any_embedded_objects_to_show?" do
    let(:edition) { build(:edition, :contact) }

    context "when there are no embedded objects present in the details" do
      before do
        edition.details = { description: "Contact details for the main office" }
      end

      it "returns false" do
        expect(edition.any_embedded_objects_to_show?).to be false
      end
    end

    context "when more than one embedded object is present in the details" do
      before do
        edition.details = {
          "email_addresses" => {
            "main_email" => { "title" => "Main email", "email_address" => "email@example.com" },
          },
          "telephones" => {
            "telephone-1" => {
              "title" => "Telephone 1",
              "telephone_numbers" => [
                { "label" => "General enquiries", "telephone_number" => "0300 123 123" },
              ],
            },
          },
        }
      end

      it "returns true" do
        expect(edition.any_embedded_objects_to_show?).to be true
      end
    end

    context "when one embedded object is present in the details" do
      before do
        edition.details = {
          "email_addresses" => {
            "main_email" => { "title" => "Main email", "email_address" => "email@example.com" },
          },
        }
      end

      it "returns true" do
        expect(edition.any_embedded_objects_to_show?).to be true
      end
    end
  end

  describe "#show_embed_codes?" do
    %i[published scheduled].each do |state|
      context "when in the '#{state}' state" do
        before { edition.state = state }

        it "returns true" do
          expect(edition.show_embed_codes?).to be true
        end
      end
    end

    (Edition.available_states - %i[published scheduled]).each do |state|
      context "when in the non-published/scheduled state '#{state}'" do
        before { edition.state = state }

        it "returns false" do
          expect(edition.show_embed_codes?).to be false
        end
      end
    end
  end

  describe "#update_object_with_details" do
    before do
      edition.details["something"] = {
        "my-thing" => { "title" => "My thing", "something" => "else", "boolean" => true },
      }
    end

    it "updates a given object's details" do
      edition.update_object_with_details(
        "something", "my-thing",
        { "title" => "My thing", "something" => "changed", "boolean" => true }
      )

      expect(edition.details["something"]).to eq(
        {
          "my-thing" => { "title" => "My thing", "something" => "changed", "boolean" => true },
        },
      )
    end

    it "keeps the original key if the title changes" do
      edition.update_object_with_details(
        "something", "my-thing",
        { "title" => "Other thing", "something" => "changed", "boolean" => true }
      )

      expect(edition.details["something"]).to eq(
        {
          "my-thing" => { "title" => "Other thing", "something" => "changed", "boolean" => true },
        },
      )
    end

    context "when an object has an array" do
      before do
        edition.details["something"] = {
          "my-thing" => {
            "title" => "My thing",
            "array_items" => [
              { "name" => "item 1" },
              { "name" => "item 2" },
              { "name" => "item 3" },
            ],
          },
        }
      end

      it "removes deleted items from the array, as well as the `_destroy` markers" do
        edition.update_object_with_details("something", "my-thing", {
          "title" => "My thing",
          "array_items" => [
            { "name" => "item 1", "_destroy" => "0" },
            { "name" => "item 2", "_destroy" => "1" },
            { "name" => "item 3", "_destroy" => "0" },
          ],
        })

        expect(edition.details["something"]).to eq(
          {
            "my-thing" => {
              "title" => "My thing",
              "array_items" => [
                { "name" => "item 1" },
                { "name" => "item 3" },
              ],
            },
          },
        )
      end
    end
  end

  describe "#has_entries_for_subschema_id?" do
    it "returns false when there are no entries for a subschema ID" do
      edition.details["foo"] = {}

      expect(edition.has_entries_for_subschema_id?("foo")).to be false
    end

    it "returns true when there entries for a subschema ID" do
      edition.details["foo"] = { "something" => { "foo" => "bar" } }

      expect(edition.has_entries_for_subschema_id?("foo")).to be true
    end
  end

  describe "#has_multiple_subschema_entries?" do
    before do
      document = build(:document)
      allow(document).to receive(:schema).and_return(double(subschemas: subschemas))
      edition.document = document
    end

    let(:subschemas) do
      [
        double(:subschema, id: "email_addresses", block_type: "email_addresses"),
        double(:subschema, id: "contact_links", block_type: "contact_links"),
      ]
    end

    context "when there are multiple entries for a single subschema" do
      before do
        edition.details = {
          "email_addresses" => {
            "email" => { "email_address" => "roger@example.com" },
            "email-1" => { "email_address" => "smith@example.com" },
          },
        }
      end

      it "returns true" do
        expect(edition.has_multiple_subschema_entries?).to be true
      end
    end

    context "when there is one entry for one subschema and another entry for 2nd subschema" do
      before do
        edition.details = {
          "email_addresses" => {
            "email" => { "email_address" => "roger@example.com" },
          },
          "contact_links" => {
            "contact_link" => { "url" => "https://info.example.com" },
          },
        }
      end

      it "returns true" do
        expect(edition.has_multiple_subschema_entries?).to be true
      end
    end

    context "when there is only one entry in total" do
      before do
        edition.details = {
          "email_addresses" => {
            "email" => { "email_address" => "roger@example.com" },
          },
        }
      end

      it "returns false" do
        expect(edition.has_multiple_subschema_entries?).to be false
      end
    end
  end

  describe "#first_edition?" do
    context "when the associated document has 0 published editions" do
      let(:edition) do
        create(:edition, :scheduled, document: create(:document))
      end

      it "returns true" do
        expect(edition.first_edition?).to be true
      end
    end

    context "when the document has 1 published edition and a further one scheduled" do
      let(:first_published_edition) do
        create(:edition, :published, document: create(:document))
      end

      let(:further_edition) { create(:edition, :scheduled, document: first_published_edition.document) }

      context "and we are considering that first published edition" do
        it "returns true" do
          expect(first_published_edition.first_edition?).to be true
        end
      end

      context "and we are considering a further edition" do
        it "returns false" do
          expect(further_edition.first_edition?).to be false
        end
      end
    end
  end

  describe "#default_order" do
    let(:details) do
      {
        "telephones" => {
          "telephone_1" => {
            "something" => "here",
          },
        },
        "addresses" => {
          "address_1" => {
            "something" => "here",
          },
        },
        "email_addresses" => {
          "email_address_1" => {
            "something" => "here",
          },
          "email_address_2" => {
            "something" => "here",
          },
        },
        "contact_links" => {
          "contact_link_1" => {
            "something" => "here",
          },
        },
      }
    end
    let(:edition) { create(:edition, document:, details:) }
    let(:subschemas) do
      [
        double(:subschema, id: "email_addresses", block_type: "email_addresses", group_order: 1),
        double(:subschema, id: "telephones", block_type: "telephones", group_order: 4),
        double(:subschema, id: "addresses", block_type: "addresses", group_order: 2),
        double(:subschema, id: "contact_links", block_type: "contact_links", group_order: 3),
      ]
    end
    let(:schema) { double(:schema, subschemas: subschemas, body: {}) }
    let(:document) { build(:document) }

    before do
      allow(document).to receive(:schema).and_return(schema)
    end

    it "returns the default order" do
      expect(edition.default_order).to eq(
        %w[
          email_addresses.email_address_1
          email_addresses.email_address_2
          addresses.address_1
          contact_links.contact_link_1
          telephones.telephone_1
        ],
      )
    end
  end

  describe "#is_scheduling?" do
    it "should return true if the edition is being scheduled" do
      edition.scheduled_for_publication_at = Time.zone.now
      expect(edition.is_scheduling?).to be true
    end

    it "should return false if the edition is not being scheduled" do
      edition.scheduled_for_publication_at = nil
      expect(edition.is_scheduling?).to be false
    end
  end

  describe "#is_deletable?" do
    it "should return true if the edition is not published" do
      Edition.in_progress_states.each do |state|
        edition.state = state
        expect(edition.is_deletable?).to be true
      end
    end

    it "should return false if the edition is finalised" do
      Edition.finalised_states.each do |state|
        edition.state = state
        expect(edition.is_deletable?).to be false
      end
    end
  end
end
