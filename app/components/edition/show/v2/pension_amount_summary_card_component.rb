class Edition::Show::V2::PensionAmountSummaryCardComponent < Document::Index::V2::SummaryCardComponent
  def initialize(edition:)
    @edition = edition
    @document = edition.document
  end

  def title
    "Amount details"
  end

  def rows
    [
      { key: "Amount", value: @edition.pension_amount.amount_label },
      { key: "Frequency", value: @edition.pension_amount.frequency_label.humanize },
    ]
  end

  def summary_card_actions
    [
      {
        label: "Edit",
        href: edit_v2_pension_document_edition_pension_amount_path(@document, @edition),
      },
    ]
  end
end
