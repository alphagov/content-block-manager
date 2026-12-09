RSpec.describe "V2 pension editions routing", type: :routing do
  before do
    document = FactoryBot.create(:v2_document, id: 1234)
    FactoryBot.create(:v2_pension_edition, id: 5678, document: document)
  end

  describe "V2 namespace" do
    describe "Nested pension edition routes" do
      describe "V2 pension editions controller" do
        it "routes 'v2/documents/:document_id/editions/:id/edit' to 'v2/pension_editions#edit'" do
          expect(get: "/v2/documents/1234/editions/5678/edit").to route_to("v2/pension_editions#edit", document_id: "1234", id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:id' to 'v2/pension_editions#update'" do
          expect(put: "/v2/documents/1234/editions/5678").to route_to("v2/pension_editions#update", document_id: "1234", id: "5678")
          expect(patch: "/v2/documents/1234/editions/5678").to route_to("v2/pension_editions#update", document_id: "1234", id: "5678")
        end

        it "routes '/v2/documents/:document_id/editions/new' to 'v2/pension_editions#new'" do
          expect(get: "/v2/documents/1234/editions/new").to route_to("v2/pension_editions#new", document_id: "1234")
        end

        it "routes 'v2/documents/:document_id/editions' to 'v2/pension_editions#create'" do
          expect(post: "/v2/documents/1234/editions").to route_to("v2/pension_editions#create", document_id: "1234")
        end
      end

      describe "V2 pension amounts controller" do
        it "routes 'v2/documents/:document_id/editions/:edition_id/edit/pension-amount/:id' to 'v2/pension_amounts#new'" do
          expect(get: "/v2/documents/1234/editions/5678/pension-amount/new").to route_to("v2/pension_amounts#new", document_id: "1234", edition_id: "5678")
        end

        it "routes 'v2/documents/:document_id/editions/:edition_id/pension-amount/:id' to 'v2/pension_amounts#create'" do
          expect(post: "/v2/documents/1234/editions/5678/pension-amount").to route_to("v2/pension_amounts#create", document_id: "1234", edition_id: "5678")
        end
      end
    end

    describe "Un-nested pension edition routes" do
      describe "V2 pension editions controller" do
        it "routes 'v2/pension_editions/new' to 'v2/pension_editions#new'" do
          expect(get: "/v2/pension_editions/new").to route_to("v2/pension_editions#new")
        end

        it "routes 'v2/pension_editions' to 'v2/pension_editions#create'" do
          expect(post: "/v2/pension_editions").to route_to("v2/pension_editions#create")
        end
      end
    end
  end
end
