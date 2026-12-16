RSpec.describe "V2::PensionAmounts", type: :request do
  setup do
    logout
    user = create(:user)
    login_as(user)
  end

  let(:frequency_options) { ["Select a frequency", "a day", "a week", "a month", "a year"] }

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

      it "will not pre-populate the form fields" do
        expect(assigns(:edition).amount).to be_nil

        expect(page).to have_css("form[action='#{v2_pension_document_edition_pension_amount_path(edition.document, edition)}']") do |form|
          expect(form.find_field("edition[pension_amount_attributes][amount]").value).to be_blank
          expect(form.find_field("edition[pension_amount_attributes][frequency]").value).to be_blank
        end
      end

      it "renders the dropdown with the frequency options" do
        expect(page).to have_select(
          "pension_amount_frequency",
          options: frequency_options,
        )
      end
    end
  end

  describe "POST /v2/documents/:document_id/editions/:edition_id/pension-amount" do
    let(:edition) do
      create(:v2_pension_edition, title: "Old Title", description: "Old")
    end

    let(:document) { edition.document }

    let(:empty_form_attributes) do
      {
        edition: {
          pension_amount_attributes: {
            amount: nil,
            frequency: nil,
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
      let(:valid_form_attributes) do
        {
          edition: {
            pension_amount_attributes: {
              amount: "110.45",
              frequency: "weekly",
            },
          },
        }
      end

      context "when the pension edition has no existing amount value" do
        it "creates and associates the pension amount with the edition" do
          post v2_pension_document_edition_pension_amount_path(document, edition), params: valid_form_attributes

          edition.reload
          expect(edition.pension_amount).to be_present
          expect(edition.pension_amount.amount).to eq(110.45)
          expect(edition.pension_amount.frequency).to eq("weekly")
        end
      end

      context "when the edition is a first edition" do
        before do
          allow(V2::Document).to receive(:find).with(document.id.to_s).and_return(document)
          allow(document).to receive(:is_new_block?).and_return(true)
        end

        it "redirects to the review path with the creation success message" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: valid_form_attributes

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

      it "retains the values in the form" do
        partially_valid_amount_attributes =
          {
            edition: {
              pension_amount_attributes: {
                amount: "hello world",
                frequency: "yearly",
              },
            },
          }

        post v2_pension_document_edition_pension_amount_path(document, edition),
             params: partially_valid_amount_attributes

        expect(page).to have_css("form[action='#{v2_pension_document_edition_pension_amount_path(edition.document, edition)}']") do |form|
          expect(form.find_field("edition[pension_amount_attributes][amount]").value).to eq("hello world")
          expect(form.find_field("edition[pension_amount_attributes][frequency]").value).to eq("yearly")
        end
      end

      context "with an empty values" do
        it "renders blank submission errors" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: empty_form_attributes

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Enter an amount")
          expect(page).to have_css(".govuk-error-message", text: "Enter an amount")

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Select how often the amount is paid")
          expect(page).to have_css(".govuk-error-message", text: "Select how often the amount is paid")
        end
      end

      context "with a string amount value" do
        it "renders a must be a number error" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: string_amount_attributes

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Amount must be a number")
          expect(page).to have_css(".govuk-error-message", text: "Amount must be a number")
        end
      end

      context "with a negative amount value" do
        it "renders a must be a number error" do
          post v2_pension_document_edition_pension_amount_path(document, edition),
               params: negative_amount_attributes

          expect(page).to have_css(".gem-c-error-summary__list-item", text: "Amount must be £0 or more")
          expect(page).to have_css(".govuk-error-message", text: "Amount must be £0 or more")
        end
      end
    end
  end

  describe "GET /v2/documents/:document_id/editions/:edition_id/pension-amount/edit" do
    let(:pension_amount) { build(:v2_pension_amount) }
    let(:pension_edition) { create(:v2_pension_edition, pension_amount:) }

    before do
      get edit_v2_pension_document_edition_pension_amount_path(pension_edition.document, pension_edition)
    end

    it "renders the edit template with status 200" do
      expect(response).to have_http_status(:success)
      expect(response).to render_template("v2/pension_amounts/edit")
    end

    it "contains a form containing the pension amount fields" do
      expect(page).to have_css("form[action='#{v2_pension_document_edition_pension_amount_path(pension_edition.document, pension_edition)}']") do |form|
        expect(form).to have_field("pension_amount_amount")
        expect(form).to have_select(
          "pension_amount_frequency",
          options: frequency_options,
        )
        expect(form).to have_button("Save and continue")
      end
    end

    it "prepopulates the fields with the existing edition pension amount values" do
      expect(page).to have_css("form[action='#{v2_pension_document_edition_pension_amount_path(pension_edition.document, pension_edition)}']") do |form|
        expect(form.find_field("edition[pension_amount_attributes][amount]").value).to eq(pension_edition.pension_amount.amount.to_s)
        expect(form.find_field("edition[pension_amount_attributes][frequency]").value).to eq(pension_edition.pension_amount.frequency)
      end
    end
  end

  describe "PATCH  /v2/documents/:document_id/editions/:edition_id/pension-amount" do
    let(:existing_edition) { create(:v2_pension_edition, pension_amount: build(:v2_pension_amount, amount: BigDecimal("145.50"), frequency: "daily")) }
    let(:updated_edition) { create(:v2_pension_edition, pension_amount: build(:v2_pension_amount, amount: BigDecimal("104.00"), frequency: "yearly")) }

    let(:existing_params) do
      {
        edition: {
          pension_amount_attributes:
            { amount: existing_edition.pension_amount.amount.to_s,
              frequency: existing_edition.pension_amount.frequency },
        },
      }
    end

    let(:updated_params) do
      {
        edition: {
          pension_amount_attributes:
            { amount: updated_edition.pension_amount.amount.to_s,
              frequency: updated_edition.pension_amount.frequency },
        },
      }
    end

    let(:invalid_params) do
      {
        edition: {
          pension_amount_attributes:
            { amount: "",
              frequency: "" },
        },
      }
    end

    it "updates an existing pension amount" do
      patch v2_pension_document_edition_pension_amount_path(existing_edition.document, existing_edition), params: updated_params

      existing_edition.reload
      expect(existing_edition.pension_amount.amount).to eq(updated_edition.pension_amount.amount)
      expect(existing_edition.pension_amount.frequency).to eq(updated_edition.pension_amount.frequency)
    end

    it "redirects to the pre publication review page with an update success message" do
      patch v2_pension_document_edition_pension_amount_path(existing_edition.document, existing_edition), params: updated_params

      expect(response).to redirect_to(v2_document_edition_pre_publication_review_path(existing_edition.document, existing_edition))
    end

    context "with invalid parameters" do
      it "does not update the pension amount" do
        original_pension_amount = existing_edition.pension_amount
        patch v2_pension_document_edition_pension_amount_path(existing_edition.document, existing_edition), params: invalid_params
        existing_edition.reload
        expect(existing_edition.pension_amount).to eq(original_pension_amount)
      end

      it "returns unprocessable content status" do
        patch v2_pension_document_edition_pension_amount_path(existing_edition.document, existing_edition), params: invalid_params

        expect(response).to have_http_status(:unprocessable_content)
      end

      it "renders the edit template with an error on the amount field" do
        patch v2_pension_document_edition_pension_amount_path(existing_edition.document, existing_edition), params: invalid_params

        expect(response).to render_template("v2/pension_amounts/edit")

        puts response.body

        expect(page).to have_css(".gem-c-error-summary__list-item", text: "Enter an amount")
        expect(page).to have_css(".gem-c-error-summary__list-item", text: "Select how often the amount is paid")

        expect(page).to have_css(".govuk-error-message", text: "Enter an amount")
        expect(page).to have_css(".govuk-error-message", text: "Select how often the amount is paid")
      end
    end
  end
end
