RSpec.describe Edition::Show::V2::PensionAmountSummaryCardComponent, type: :component do
  include Rails.application.routes.url_helpers

  let(:amount) { BigDecimal("200.10") }
  let(:frequency) { "monthly" }
  let(:pension_amount) { build(:v2_pension_amount, amount:, frequency:) }
  let(:edition) { create(:v2_pension_edition, pension_amount:) }

  subject(:component) do
    described_class.new(
      edition: edition,
    )
  end

  describe "on render" do
    it "displays the expected title" do
      render_inline(component)

      expect(page).to have_text("Amount details")
    end

    it "displays both fields including the currency prefix" do
      render_inline(component)

      expect(page).to have_summary_row
        .with_key("Amount")
        .with_value("£200.10")
      expect(page).to have_summary_row
      .with_key("Frequency")
      .with_value("A month")
    end

    it "renders an edit action link" do
      render_inline(component)

      expected_path = edit_v2_pension_document_edition_pension_amount_path(edition.document, edition)
      expect(page).to have_link("Edit", href: expected_path)
    end
  end
end
