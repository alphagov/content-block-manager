RSpec.describe "V2 documents", type: :request do
  before do
    logout
    login_as(create(:user))
  end

  describe "GET /v2/documents" do
    let(:organisation) { build(:organisation, id: SecureRandom.uuid) }

    before do
      allow(Organisation).to receive(:all).and_return([organisation])
    end

    context "when no filters are provided in the params" do
      it "redirects to the index path with default filters" do
        get v2_documents_path

        expect(response).to redirect_to(v2_documents_path(lead_organisation: ""))
      end
    end

    context "when valid filters are provided" do
      it "renders the index page with listed documents sorted by most recently created edition" do
        document_with_older_edition = create(:v2_document)
        create(
          :v2_time_period_edition,
          document: document_with_older_edition,
          title: "Tax Year 2025",
          lead_organisation_id: organisation.id,
          created_at: 1.year.ago,
        )

        document_with_newer_edition = create(:v2_document)
        create(
          :v2_time_period_edition,
          document: document_with_newer_edition,
          title: "British Summer Time 2026",
          lead_organisation_id: organisation.id,
          created_at: 1.day.ago,
        )

        get v2_documents_path, params: { lead_organisation: "" }

        expect(response).to have_http_status(:success)
        expect(response).to render_template("v2/documents/index")

        within("[data-testid='homepage-item-0']") do |card|
          expect(card).to have_content("British Summer Time 2026")
          expect(card).to have_link("View", href: v2_document_path(document_with_newer_edition))
        end

        within("[data-testid='homepage-item-1']") do |card|
          expect(card).to have_content("Tax Year 2025")
          expect(card).to have_link("View", href: v2_document_path(document_with_older_edition))
        end
      end
    end

    context "when the DocumentFilter raises an error" do
      it "rescues the error, assigns error messages, and renders the index" do
        date_error = V2::Document::DocumentFilter::FILTER_ERROR.new(
          attribute: "last_updated_from_3i",
          full_message: "Last updated from date is invalid",
        )
        filter_error = V2::Document::DocumentFilter::InvalidFiltersError.new([date_error])

        filter = double("DocumentFilter")
        allow(V2::Document::DocumentFilter).to receive(:new).and_return(filter)

        expect(filter).to receive(:call).ordered.and_raise(filter_error)
        expect(filter).to receive(:call).ordered.and_return(V2::Document.none.page(1))

        get v2_documents_path, params: {
          last_updated_from: { "1i" => "2026", "2i" => "13", "3i" => "44" },
        }

        expect(response).to have_http_status(:success)
        expect(response).to render_template("v2/documents/index")

        expect(assigns(:errors)).to eq([date_error])
        expect(assigns(:error_summary_errors)).to eq([
          { text: "Last updated from date is invalid", href: "#last_updated_from_3i" },
        ])
      end
    end
  end

  describe "GET /v2/documents/:id" do
    let(:organisation) { build(:organisation, id: SecureRandom.uuid) }

    before do
      allow(Organisation).to receive(:all).and_return([organisation])

      stub_publishing_api_has_embedded_content_for_any_content_id(
        results: [],
        total: 0,
        order: HostContentItem::DEFAULT_ORDER,
      )
    end

    context "when a valid document ID is provided" do
      before do
        @document = create(:v2_document)

        @edition = create(
          :v2_time_period_edition,
          document: @document,
          lead_organisation_id: organisation.id,
          created_at: 1.day.ago,
        )

        allow_any_instance_of(V2::Document::Show::MetadataSummaryListComponent)
          .to receive(:current_state_label)
          .and_return("some notes about the current state")
      end

      it "renders the show page for that document" do
        get v2_document_path(@document)

        expect(response).to have_http_status(:success)
        expect(response).to render_template("v2/documents/show")
        expect(response.body).to include(@document.title)
      end

      it "renders the metadata summary list component" do
        get v2_document_path(@document)

        expect(page).to have_summary_row.with_key("Time period name").with_value(@edition.title)
        expect(page).to have_summary_row.with_key("Description").with_value(@edition.description)
        expect(page).to have_summary_row.with_key("Lead organisation").with_value(@edition.lead_organisation.name)
        expect(page).to have_summary_row.with_key("Instructions to publishers").with_value(@edition.instructions_to_publishers)
        expect(page).to have_summary_row.with_key("Status").with_value("some notes about the current state")
      end
    end

    context "when an invalid document ID is provided" do
      it "redirects to the index page with an error alert" do
        get v2_document_path(999_999_999)

        expect(response).to redirect_to(v2_documents_path(lead_organisation: ""))

        follow_redirect!

        expect(assigns(:error_summary_errors)).to eq([{ text: "Document with ID 999999999 not found" }])
      end
    end
  end

  describe "GET /v2/documents/new" do
    it "renders the new document template" do
      get new_v2_document_path

      expect(response).to render_template("v2/documents/new")
    end
  end

  describe "POST v2/documents" do
    context "when passed a time period block type param" do
      it "redirects to the new time period edition path" do
        post v2_documents_path, params: { block_type: "time_period" }

        expect(response).to redirect_to(new_v2_time_period_edition_path)
      end
    end

    context "when passed a pension block type param" do
      it "redirects to the new penson edition path" do
        post v2_documents_path, params: { block_type: "pension" }

        expect(response).to redirect_to(new_v2_pension_edition_path)
      end
    end

    context "when passed an empty block type param" do
      it "redirects to the new v2 document path with an error message" do
        post v2_documents_path, params: { block_type: "" }

        expect(response).to redirect_to(new_v2_document_path)
        follow_redirect!
        expect(response.body).to include(I18n.t("activerecord.errors.models.v2/document.attributes.block_type.blank"))
      end
    end
  end
end
