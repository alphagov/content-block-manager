RSpec.describe "V2::InternalNotes", type: :request do
  let(:organisation) { build(:organisation, id: SecureRandom.uuid) }
  let(:document) { create(:v2_document, block_type: "time_period") }
  let(:edition) { create(:v2_time_period_edition, document: document, state: "draft", lead_organisation_id: organisation.id) }
  let!(:date_range) { create(:v2_time_period_date_range, edition: edition) }

  before do
    logout
    login_as(create(:user))
    allow(Organisation).to receive(:all).and_return([organisation])
  end

  let(:request_url) { "/v2/documents/#{document.id}/editions/#{edition.id}/internal-note" }

  describe "GET /v2/documents/:document_id/editions/:edition_id/internal-note" do
    context "when the edition exists and is valid" do
      before { get request_url }

      it "renders the internal note form page" do
        expect(response).to have_http_status(:ok)
        expect(response).to render_template("v2/editions/workflow/internal_note")
      end

      it "renders the correct page title" do
        expect(response.body).to include("Add an internal note")
      end
    end

    context "when the edition does not exist" do
      let(:request_url) { "/v2/documents/#{document.id}/editions/invalid_id/internal-note" }

      it "responds with a 404 Not Found" do
        get request_url
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /v2/documents/:document_id/editions/:edition_id/update-internal-note" do
    context "when the text box is populated" do
      let(:valid_params) { { edition: { internal_change_note: "An internal change note" } } }

      it "stores the internal note, and redirects to the change note page with a success flash" do
        patch v2_document_edition_update_internal_note_path(document_id: document.id, edition_id: edition.id, params: valid_params)

        expect(response).to redirect_to("/v2/documents/#{document.id}/editions/#{edition.id}/change-note")
        expect(flash[:success]).to eq("Internal note saved")
        expect(edition.reload.internal_change_note).to eq("An internal change note")
      end
    end

    context "when the text box is not populated" do
      let(:valid_params) { { edition: { internal_change_note: "" } } }

      context "when there is an existing internal note" do
        before do
          edition.update!(internal_change_note: "An internal change note")
          edition.save
        end

        it "redirects to the change note page with a 'removed' flash" do
          patch v2_document_edition_update_internal_note_path(document_id: document.id, edition_id: edition.id, params: valid_params)

          expect(response).to redirect_to("/v2/documents/#{document.id}/editions/#{edition.id}/change-note")
          expect(flash[:success]).to eq("Internal note removed")
          expect(edition.reload.internal_change_note).to be_nil
        end
      end

      context "when there is no existing internal note" do
        before do
          edition.update!(internal_change_note: nil)
        end

        it "redirects to the pre-publication change note page with a 'left blank' flash" do
          patch v2_document_edition_update_internal_note_path(document_id: document.id, edition_id: edition.id, params: valid_params)

          expect(response).to redirect_to("/v2/documents/#{document.id}/editions/#{edition.id}/change-note")
          expect(flash[:success]).to eq("Internal note left blank")
          expect(edition.reload.internal_change_note).to be_nil
        end
      end
    end
  end
end
