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

  describe "GET /v2/documents/:document_id/editions/:edition_id/edit" do
    let(:organisation) { build(:organisation) }
    let(:pension_edition) { create(:v2_pension_edition, lead_organisation_id: organisation.id, instructions_to_publishers: "Please follow the instructions.") }

    before do
      allow(Organisation).to receive(:all).and_return([organisation])

      get edit_v2_pension_document_edition_path(pension_edition.document, pension_edition)
    end

    it "renders the edit template with status 200" do
      expect(response).to have_http_status(:success)
      expect(response).to render_template("v2/editions/edit")
    end

    it "contains a form allowing the common metadata fields to be provided" do
      expect(page).to have_css("form[action='#{v2_pension_document_edition_path(pension_edition.document, pension_edition)}']") do |form|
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

    it "prepopulates the fields with the existing edition metadata values" do
      expect(page).to have_css("form[action='#{v2_pension_document_edition_path(pension_edition.document, pension_edition)}']") do |form|
        expect(form.find_field("edition[title]").value).to eq(pension_edition.title)
        expect(form.find_field("edition[description]").value).to eq(pension_edition.description)
        expect(form.find_field("edition[lead_organisation_id]").value).to eq(pension_edition.lead_organisation_id)
        expect(form.find_field("edition[instructions_to_publishers]").value).to eq(pension_edition.instructions_to_publishers)
      end
    end
  end

  describe "PATCH /v2/documents/:document_id/editions/:edition_id" do
    let(:existing_params) do
      { title: "Existing Edition",
        description: "Existing description",
        lead_organisation_id: SecureRandom.uuid,
        instructions_to_publishers: "Existing instructions" }
    end

    let(:updated_params) do
      { title: "Updated Edition",
        description: "Updated description",
        lead_organisation_id: SecureRandom.uuid,
        instructions_to_publishers: "Updated instructions" }
    end

    let(:invalid_params) do
      { title: "",
        description: "",
        lead_organisation_id: nil,
        instructions_to_publishers: "" }
    end

    let(:existing_edition) { create(:v2_pension_edition, **existing_params) }

    let(:updated_edition) { create(:v2_pension_edition, **updated_params) }

    let(:lead_organisation) { build(:organisation, id: SecureRandom.uuid) }

    before do
      allow(Organisation).to receive(:all).and_return([])
    end

    it "updates an existing time period edition" do
      patch v2_pension_document_edition_path(existing_edition.document, existing_edition), params: { edition: updated_params }

      existing_edition.reload
      expect(existing_edition.title).to eq(updated_edition.title)
      expect(existing_edition.description).to eq(updated_edition.description)
      expect(existing_edition.lead_organisation_id).to eq(updated_edition.lead_organisation_id)
      expect(existing_edition.instructions_to_publishers).to eq(updated_edition.instructions_to_publishers)
    end

    context "with invalid parameters" do
      it "does not update the pension edition and re-renders the form with errors" do
        patch v2_pension_document_edition_path(existing_edition.document, existing_edition), params: { edition: invalid_params }

        expect(response).to have_http_status(:unprocessable_content)
        expect(response).to render_template("v2/editions/edit")

        expect(page).to have_css(".gem-c-error-summary__list-item", text: "Title cannot be blank")
        expect(page).to have_css(".gem-c-error-summary__list-item", text: "Lead organisation cannot be blank")

        expect(page).to have_css(".govuk-error-message", text: "Title cannot be blank")
        expect(page).to have_css(".govuk-error-message", text: "Lead organisation cannot be blank")

        existing_edition.reload
        expect(existing_edition.title).to eq(existing_params[:title])
        expect(existing_edition.description).to eq(existing_params[:description])
        expect(existing_edition.lead_organisation_id).to eq(existing_params[:lead_organisation_id])
        expect(existing_edition.instructions_to_publishers).to eq(existing_params[:instructions_to_publishers])
      end
    end

    context "when the edition has no associated pension amount" do
      let(:edition_without_pension_amount) { create(:v2_pension_edition, pension_amount: nil, lead_organisation_id: lead_organisation.id) }
      let(:document) { edition_without_pension_amount.document }

      before do
        allow(Organisation).to receive(:find).and_return(lead_organisation)
      end

      it "redirects to the edit pension amount page" do
        patch v2_pension_document_edition_path(document, edition_without_pension_amount), params: { edition: updated_params }

        expect(response).to redirect_to(edit_v2_pension_document_edition_pension_amount_path(document, edition_without_pension_amount))
        follow_redirect!
      end
    end

    context "when the edition has an associated pension amount" do
      let(:document) { create(:v2_document, block_type: "pension") }
      let(:edition_with_pension_amount) { create(:v2_pension_edition, pension_amount: build(:v2_pension_amount), lead_organisation_id: lead_organisation.id, document: document) }

      before do
        allow(Organisation).to receive(:find).and_return(lead_organisation)
      end

      context "when the edition is a first edition" do
        before do
          allow(V2::Document).to receive(:find).with(document.id.to_s).and_return(document)
          allow(document).to receive(:is_new_block?).and_return(true)
        end

        it "redirects to the review path with the update success message" do
          patch v2_pension_document_edition_path(edition_with_pension_amount.document, edition_with_pension_amount), params: { edition: updated_params }
          expect(response).to redirect_to(v2_document_edition_pre_publication_review_path(edition_with_pension_amount.document, edition_with_pension_amount))
          follow_redirect!
          expect(response.body).to include(I18n.t("v2.pension_edition.update.success"))
        end
      end
    end
  end
end
