RSpec.describe V2::Edition::ValidatesUniquenessOfTitle do
  describe "encourage uniqueness of title, using 'editing_title' context" do
    let(:document) { build(:v2_document) }
    let(:edition) { build(:v2_time_period_edition, title: "A unique title", document: document) }

    it "is valid with a unique title" do
      expect(edition).to be_valid(:editing_title)
    end

    context "when a different document has an edition with the same title" do
      before do
        create(:v2_time_period_edition, title: "A unique title", document: create(:v2_document))
      end

      it "is invalid with a non-unique title" do
        expect(edition).not_to be_valid(:editing_title)
        expect(edition.errors[:title]).to include(I18n.t("activerecord.errors.models.edition.title.not_unique"))
      end

      it "is valid when the uniqueness check is overridden" do
        edition.accept_risk_of_duplicate_title = true

        expect(edition).to be_valid(:editing_title)
      end

      it "is valid when the block has a published edition" do
        previous_edition = create(:v2_time_period_edition, document:, state: "published")
        edition.document.editions << previous_edition

        expect(edition).to be_valid(:editing_title)
      end
    end

    context "when the same document has an edition with the same title" do
      before do
        create(:v2_time_period_edition, title: "A unique title", document: document)
      end

      it "is valid because editions of the same document can share titles" do
        expect(edition).to be_valid(:editing_title)
      end
    end
  end
end
