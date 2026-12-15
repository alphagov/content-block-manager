RSpec.describe "V2::PensionAmounts", type: :request do
  setup do
    logout
    user = create(:user)
    login_as(user)
  end

  describe "GET /v2/documents/:document_id/editions/:edition_id/pension-amount/new" do
    context "with no previous pension edition" do
      let(:edition) { create(:v2_pension_edition) }

      before do
        get new_v2_pension_document_edition_pension_amount_path(edition.document, edition)
      end

      it "renders the new template successfully" do
        expect(response).to have_http_status(:success)
        expect(response).to render_template("v2/pension_amounts/new")
      end

      it "will not pre-populate the amount field" do
        expect(assigns(:edition).amount).to be_nil

        expect(page).to have_css("form[action='#{v2_pension_document_edition_pension_amount_path(edition.document, edition)}']") do |form|
          expect(form.find_field("edition[pension_amount_attributes][amount]").value).to be_blank
        end
      end
    end
  end

  describe "POST /v2/documents/:document_id/editions/:edition_id/pension-amount" do
    let(:edition) do
      create(:v2_pension_edition, title: "Old Title", description: "Old")
    end

    let(:document) { edition.document }

    let(:empty_amount_attributes) do
      {
        edition: {
          pension_amount_attributes: {
            amount: nil,
          },
        },
      }
    end

    let(:string_amount_attributes) do
      {
        edition: {
          pension_amount_attributes: {
            amount: "hello world",
          },
        },
      }
    end

    let(:empty_amount_attributes) do
      {
        edition: {
          pension_amount_attributes: {
            amount: "",
          },
        },
      }
    end

    let(:negative_amount_attributes) do
      {
        edition: {
          pension_amount_attributes: {
            amount: "-5",
          },
        },
      }
    end

    context "with valid parameters" do
      let(:valid_amount_attributes) do
        {
          edition: {
            pension_amount_attributes: {
              amount: "110.45",
            },
          },
        }
      end

      context "when the pension edition has no amount value" do
        it "creates and associates the pension amount with the edition" do
          post v2_pension_document_edition_pension_amount_path(document, edition), params: valid_amount_attributes

          edition.reload
          expect(edition.pension_amount).to be_present
          expect(edition.pension_amount.amount).to eq(110.45)
        end
      end

      context "when the edition is a first edition" do
        before do
          allow(V2::Document).to receive(:find).with(document.id.to_s).and_return(document)
          allow(document).to receive(:is_new_block?).and_return(true)
        end

        it "redirects to the review path with the creation success message" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: valid_amount_attributes

          expect(response).to redirect_to(v2_document_edition_pre_publication_review_path(document, edition))
          expect(flash[:success]).to eq(I18n.t("v2.pension_edition.create.success"))
        end
      end
    end

    context "with invalid parameters" do
      it "does not update the edition" do
        post v2_pension_document_edition_pension_amount_path(document, edition),
             params: string_amount_attributes
        edition.reload
        expect(edition.pension_amount).to be_nil
      end

      it "returns unprocessable content status" do
        post v2_pension_document_edition_pension_amount_path(document, edition),
             params: string_amount_attributes
        expect(response).to have_http_status(:unprocessable_content)
      end

      it "renders the new template" do
        post v2_pension_document_edition_pension_amount_path(document, edition),
             params: string_amount_attributes
        expect(response).to render_template(:new)
      end

      context "with a string value" do
        it "renders a must be a number error" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: string_amount_attributes

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Amount must be a number")
          expect(page).to have_css(".govuk-error-message", text: "Amount must be a number")
        end
      end

      context "with an empty value" do
        it "renders a blank submission error" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: empty_amount_attributes

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Enter an amount")
          expect(page).to have_css(".govuk-error-message", text: "Enter an amount")
        end
      end

      context "with a negative value" do
        it "renders a must be a number error" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: negative_amount_attributes

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Amount must be £0 or more")
          expect(page).to have_css(".govuk-error-message", text: "Amount must be £0 or more")
        end
      end
    end
  end
end
