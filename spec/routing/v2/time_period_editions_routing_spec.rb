RSpec.describe "V2 time period editions routing", type: :routing do
  before do
    document = FactoryBot.create(:v2_document, id: 1234)
    FactoryBot.create(:v2_time_period_edition, id: 5678, document: document)
  end

  describe "V2 namespace" do
    describe "Nested time period edition routes" do
      describe "V2 Time period editions controller" do
        it "routes 'v2/documents/:document_id/editions/:id/edit' to 'v2/time_period_editions#edit'" do
          expect(get: "/v2/documents/1234/editions/5678/edit").to route_to("v2/time_period_editions#edit", document_id: "1234", id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:id' to 'v2/time_period_editions#update'" do
          expect(put: "/v2/documents/1234/editions/5678").to route_to("v2/time_period_editions#update", document_id: "1234", id: "5678")
          expect(patch: "/v2/documents/1234/editions/5678").to route_to("v2/time_period_editions#update", document_id: "1234", id: "5678")
        end

        it "routes '/v2/documents/:document_id/editions/new' to 'v2/time_period_editions#new'" do
          expect(get: "/v2/documents/1234/editions/new").to route_to("v2/time_period_editions#new", document_id: "1234")
        end

        it "routes 'v2/documents/:document_id/editions' to 'v2/time_period_editions#create'" do
          expect(post: "/v2/documents/1234/editions").to route_to("v2/time_period_editions#create", document_id: "1234")
        end
      end

      describe "V2 Time period date ranges controller" do
        it "routes 'v2/documents/:document_id/editions/:edition_id/edit/date-range/:id' to 'v2/time_period_date_ranges#edit'" do
          expect(get: "/v2/documents/1234/editions/5678/date-range/edit").to route_to("v2/time_period_date_ranges#edit", document_id: "1234", edition_id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:edition_id/date-range/:id' to 'v2/time_period_date_ranges#update'" do
          expect(put: "/v2/documents/1234/editions/5678/date-range").to route_to("v2/time_period_date_ranges#update", document_id: "1234", edition_id: "5678")
          expect(patch: "/v2/documents/1234/editions/5678/date-range").to route_to("v2/time_period_date_ranges#update", document_id: "1234", edition_id: "5678")
        end
      end

      describe "V2 Internal Notes controller" do
        it "routes 'v2/documents/:document_id/editions/:id/internal-note' to 'v2/internal_notes#internal_note'" do
          expect(get: "/v2/documents/1234/editions/5678/internal-note").to route_to("v2/internal_notes#internal_note", document_id: "1234", edition_id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:id/update-internal-note' to 'v2/internal_notes#update_internal_note'" do
          expect(patch: "/v2/documents/1234/editions/5678/update-internal-note").to route_to("v2/internal_notes#update_internal_note", document_id: "1234", edition_id: "5678")
        end
      end

      describe "V2 Change Notes controller" do
        it "routes 'v2/documents/:document_id/editions/:id/change-note' to 'v2/change_notes#change_note'" do
          expect(get: "/v2/documents/1234/editions/5678/change-note").to route_to("v2/change_notes#change_note", document_id: "1234", edition_id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:id/update-change-note' to 'v2/change_notes#update_change_note'" do
          expect(patch: "/v2/documents/1234/editions/5678/update-change-note").to route_to("v2/change_notes#update_change_note", document_id: "1234", edition_id: "5678")
        end
      end

      describe "V2 Pre publication review controller" do
        it "routes 'v2/documents/:document_id/editions/:id/review' to 'v2/pre_publication_reviews#review'" do
          expect(get: "/v2/documents/1234/editions/5678/review").to route_to("v2/pre_publication_reviews#review", document_id: "1234", edition_id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:id/complete-workflow' to 'v2/pre_publication_reviews#complete_workflow'" do
          expect(post: "/v2/documents/1234/editions/5678/complete-workflow").to route_to("v2/pre_publication_reviews#complete_workflow", document_id: "1234", edition_id: "5678")
        end
      end
    end

    describe "Un-nested time period edition routes" do
      describe "V2 Time period editions controller" do
        it "routes 'v2/time_period_editions/new' to 'v2/time_period_editions#new'" do
          expect(get: "/v2/time_period_editions/new").to route_to("v2/time_period_editions#new")
        end

        it "routes 'v2/time_period_editions' to 'v2/time_period_editions#create'" do
          expect(post: "/v2/time_period_editions").to route_to("v2/time_period_editions#create")
        end
      end
    end
  end
end
