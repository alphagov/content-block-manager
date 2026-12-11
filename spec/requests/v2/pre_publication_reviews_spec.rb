RSpec.describe "V2::PrePublicationReviews", type: :request do
  let(:organisation) { build(:organisation, id: SecureRandom.uuid) }
  let(:document) { create(:v2_document, block_type: "time_period") }
  let(:edition) { create(:v2_time_period_edition, document: document, state: "draft", lead_organisation_id: organisation.id) }
  let!(:date_range) { create(:v2_time_period_date_range, edition: edition) }

  before do
    logout
    login_as(create(:user))
    allow(Organisation).to receive(:all).and_return([organisation])
  end

  let(:request_url) { "/v2/documents/#{document.id}/editions/#{edition.id}/review" }

  describe "GET /v2/documents/:document_id/editions/:edition_id/review" do
    context "when the edition exists and is valid" do
      before { get request_url }

      it "renders the review page" do
        expect(response).to have_http_status(:ok)
        expect(response).to render_template("v2/editions/workflow/review")
      end

      context "when the document is a time period" do
        it "renders the time period components" do
          expect(response.body).to include("Review time period")
          expect(response.body).to include("Date range details")
        end
      end

      context "when the document is a pension" do
        let(:pension_edition) { create(:v2_pension_edition, pension_amount: build(:v2_pension_amount), lead_organisation_id: organisation.id) }

        it "renders the pension components" do
          get v2_document_edition_pre_publication_review_path(pension_edition.document, pension_edition)

          expect(response.body).to include("Review pension")
          expect(response.body).to include("Amount details")
        end
      end
    end

    context "when the edition does not exist" do
      let(:request_url) { "/v2/documents/#{document.id}/editions/invalid_id/review" }

      it "responds with a 404 Not Found" do
        get request_url
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST /v2/documents/:document_id/editions/:edition_id/complete-workflow" do
    context "when the confirmation checkbox is checked" do
      let(:valid_params) { { edition: { has_checked_content: "1" } } }
      let(:workflow_service_mock) { instance_double(V2::WorkflowCompletionService) }

      before do
        allow(V2::WorkflowCompletionService).to receive(:new).and_return(workflow_service_mock)
      end

      context "when publishing is successful" do
        before do
          allow(workflow_service_mock).to receive(:call).and_return({
            path: "/completion-path",
            flash: { foo: "bar" },
          })
        end

        it "redirects to the completion path with a flash message" do
          post v2_document_edition_complete_workflow_path(document_id: document.id, edition_id: edition.id, params: valid_params)

          expect(response).to redirect_to("/completion-path")
          expect(flash[:foo]).to eq("bar")
        end
      end
    end

    context "when the confirmation checkbox is NOT checked" do
      it "does not publish the edition and re-renders with a validation error" do
        post v2_document_edition_complete_workflow_path(document_id: document.id, edition_id: edition.id)

        expect(edition.reload).to be_draft
        expect(response).to have_http_status(:unprocessable_content)
        expect(response).to render_template("v2/editions/workflow/review")

        expect(response.body).to include("There is a problem")
        expect(response.body).to include(
          I18n.t("v2.edition.pre_publication_review.errors.confirm"),
        )
      end
    end
  end
end
