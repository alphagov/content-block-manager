RSpec.describe Edition::Show::V2::NotesSummaryCardComponent, type: :component do
  include Rails.application.routes.url_helpers

  let(:edition) do
    create(
      :v2_time_period_edition,
      instructions_to_publishers: "some instructions",
      internal_change_note: "My internal note",
    )
  end

  let(:component) do
    described_class.new(edition:)
  end

  it "shows the internal change note" do
    render_inline component

    expect(page).to have_css ".govuk-summary-list__row:nth-child(1) .govuk-summary-list__key", text: "Internal note"
    expect(page).to have_css ".govuk-summary-list__row:nth-child(1) .govuk-summary-list__value", text: "My internal note"
    expect(page).to have_css ".govuk-summary-list__row:nth-child(1) .govuk-summary-list__actions", text: "Edit"
    expect(page).to have_css ".govuk-summary-list__row:nth-child(1) .govuk-summary-list__actions a[href='#{v2_document_edition_internal_note_path(edition.document, edition)}']"
  end
end
