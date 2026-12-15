RSpec.describe "V2 pension editions", type: :request do
  before do
    logout
    login_as(create(:user))
  end

  describe "GET /v2/pension_editions/new" do
    describe "when rendering the new template" do
      before do
        allow(Organisation).to receive(:all).and_return([])

        get new_v2_pension_edition_path
      end

      it "render the 'new' template with status 200" do
        expect(response).to have_http_status(:success)
        expect(response).to render_template("v2/editions/new")
      end

      it "contains a form allowing the common metadata fields to be provided" do
        expect(page).to have_css("form[action='#{v2_pension_editions_path}']") do |form|
          expect(form).to have_field("edition[title]")
          expect(form).to have_field("edition[description]")
          expect(form).to have_field("edition[lead_organisation_id]")
          expect(form).to have_field("edition[instructions_to_publishers]")
          expect(form).to have_button("Save and continue")
        end
      end

      it "applies character limits to the title and the description fields" do
        expect(page).to have_css(".govuk-character-count[data-module='govuk-character-count'][data-maxlength='65']:has(#edition_title)")
        expect(page).to have_css(".govuk-character-count__message", text: "You can enter up to 65 characters")

        expect(page).to have_css(".govuk-character-count[data-module='govuk-character-count'][data-maxlength='165']:has(#edition_description)")
        expect(page).to have_css(".govuk-character-count__message", text: "You can enter up to 165 characters")
      end

      it "initialises a pension edition with a pension document" do
        edition = assigns(:edition)

        expect(edition).to be_a(V2::PensionEdition)
        expect(edition).to be_new_record
        expect(edition.document).to be_new_record
        expect(edition.document.block_type).to eq("pension")
      end
    end
  end

  describe "POST /v2/pension_editions" do
    let(:organisation) { instance_double(Organisation, id: SecureRandom.uuid, name: "Government Digital Service") }

    before do
      post v2_pension_editions_path(edition: { title: "test",
                                               lead_organisation_id: organisation.id,
                                               instructions_to_publishers: "foo",
                                               description: "bar" })
    end

    describe "when submitting the form" do
      it "initialises and saves a new pension edition and pension document" do
        edition = assigns(:edition)

        expect(edition).to be_a(V2::PensionEdition)
        expect(edition).to be_persisted
        expect(edition.title).to eq("test")
        expect(edition.description).to eq("bar")
        expect(edition.lead_organisation_id).to eq(organisation.id)
        expect(edition.instructions_to_publishers).to eq("foo")
        expect(edition.description).to eq("bar")
        expect(edition.document).to be_persisted
        expect(edition.document.block_type).to eq("pension")
      end

      it "redirects to the pension amount page" do
        edition = assigns(:edition)

        expect(response).to redirect_to new_v2_pension_document_edition_pension_amount_path(edition.document, edition)
        expect(response).to have_http_status(:redirect)
      end
    end
  end

  describe "POST /v2/pension_edition/:id" do
    before do
      allow(Organisation).to receive(:all).and_return([])
    end

    context "with valid parameters" do
      let(:valid_params) do
        {
          edition: {
            title: "Test pension Edition",
            description: "This is a test pension edition.",
            lead_organisation_id: SecureRandom.uuid,
            instructions_to_publishers: "Please follow the instructions.",
          },
        }
      end

      it "creates a new pension document and first edition, and redirects to the pension amount page" do
        expect {
          post v2_pension_editions_path, params: valid_params
        }.to change(V2::PensionEdition, :count).by(1).and change(V2::Document, :count).by(1)

        expected_created_edition = V2::PensionEdition.last

        expect(response).to redirect_to new_v2_pension_document_edition_pension_amount_path(expected_created_edition.document, expected_created_edition)
        follow_redirect!
      end
    end

    context "with invalid parameters" do
      let(:invalid_params) do
        {
          edition: {
            title: "", # Invalid because title is required
            lead_organisation_id: nil, # Invalid because lead_organisation_id is required
          },
        }
      end

      it "does not create a new pension edition and re-renders the form with errors" do
        expect {
          post v2_pension_editions_path, params: invalid_params
        }.not_to change(V2::PensionEdition, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response).to render_template("v2/editions/new")

        expect(page).to have_css(".gem-c-error-summary__list-item", text: "Title cannot be blank")
        expect(page).to have_css(".gem-c-error-summary__list-item", text: "Lead organisation cannot be blank")

        expect(page).to have_css(".govuk-error-message", text: "Title cannot be blank")
        expect(page).to have_css(".govuk-error-message", text: "Lead organisation cannot be blank")
      end
    end
  end
end
