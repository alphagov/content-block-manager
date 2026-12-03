RSpec.describe "V2::ChangeNotes", type: :request do
  let(:organisation) { build(:organisation, id: SecureRandom.uuid) }
  let(:document) { create(:v2_document, block_type: "time_period") }
  let(:edition) { create(:v2_time_period_edition, document: document, state: "published", major_change: false, lead_organisation_id: organisation.id) }
  let!(:date_range) { create(:v2_time_period_date_range, edition: edition) }

  before do
    logout
    login_as(create(:user))
    allow(Organisation).to receive(:all).and_return([organisation])
  end

  let(:request_url) { "/v2/documents/#{document.id}/editions/#{edition.id}/change-note" }

  describe "GET /v2/documents/:document_id/editions/:edition_id/change-note" do
    context "when the edition exists and is valid" do
      before { get request_url }

      it "renders the internal note form page" do
        expect(response).to have_http_status(:ok)
        expect(response).to render_template("v2/editions/workflow/change_note")
      end

      it "renders the correct page title" do
        expect(response.body).to include("Do you need to tell users the content has changed?")
      end

      it "conditionally hides the change_note textfield" do
        expect(page).to have_css("div.govuk-radios__conditional--hidden", text: "Describe the edit for users")
      end
    end

    context "when the edition does not exist" do
      let(:request_url) { "/v2/documents/#{document.id}/editions/invalid_id/change-note" }

      it "responds with a 404 Not Found" do
        get request_url
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /v2/documents/:document_id/editions/:edition_id/update-change-note" do
    context "when major_change is true" do
      let(:valid_params) { { edition: { major_change: true, change_note: "Change note for users" } } }
      let(:invalid_params) { { edition: { major_change: true, change_note: nil } } }

      context "when change_note is not populated" do
        it "raises an error, and retains the chosen option" do
          patch v2_document_edition_update_change_note_path(document_id: document.id, edition_id: edition.id, params: invalid_params)

          expect(response).to render_template("v2/editions/workflow/change_note")
          expect(response).to have_http_status(:unprocessable_content)
          expect(page).to have_content("Change note cannot be blank")
          expect(page).to have_field("edition[major_change]", checked: true)
        end
      end

      context "when change_note is populated" do
        it "updates the edition, and redirects to the pre-publication review page with a success flash" do
          patch v2_document_edition_update_change_note_path(document_id: document.id, edition_id: edition.id, params: valid_params)

          expect(response).to redirect_to("/v2/documents/#{document.id}/editions/#{edition.id}/review")
          expect(flash[:success]).to eq("Change note saved")
          expect(edition.reload.major_change).to be(true)
          expect(edition.change_note).to eq("Change note for users")
        end
      end
    end

    context "when major_change is false" do
      let(:valid_params) { { edition: { major_change: false, change_note: nil } } }
      let(:valid_params_with_change_note) { { edition: { major_change: false, change_note: "I shouldn't be saved" } } }

      context "when change_note is not populated" do
        it "updates the edition, and redirects to the pre-publication review page with a success flash" do
          patch v2_document_edition_update_change_note_path(document_id: document.id, edition_id: edition.id, params: valid_params)

          expect(response).to redirect_to("/v2/documents/#{document.id}/editions/#{edition.id}/review")
          expect(edition.reload.major_change).to be(false)
        end
      end

      context "when change_note is populated" do
        it "updates the edition but does not record the change note, and redirects to the pre-publication review page with a success flash" do
          patch v2_document_edition_update_change_note_path(document_id: document.id, edition_id: edition.id, params: valid_params_with_change_note)

          expect(response).to redirect_to("/v2/documents/#{document.id}/editions/#{edition.id}/review")
          expect(edition.reload.major_change).to be(false)
          expect(edition.change_note).to be(nil)
        end
      end
    end

    context "when major_change is blank" do
      let(:invalid_params) { { edition: { major_change: nil, change_note: nil } } }

      it "shows an error if major_change is blank" do
        patch v2_document_edition_update_change_note_path(document_id: document.id, edition_id: edition.id, params: invalid_params)

        expect(page).to have_text(I18n.t("activerecord.errors.models.edition.attributes.major_change.inclusion"))
      end
    end
  end
end
