class Edition::Show::V2::NotesSummaryCardComponent < ViewComponent::Base
  def initialize(edition:)
    @edition = edition
  end

private

  attr_reader :edition

  def title
    "Notes"
  end

  def rows
    [internal_change_note_item]
  end

  def internal_change_note_item
    {
      key: "Internal note",
      value: edition.internal_change_note.presence || "None",
      actions: [
        {
          label: "Edit",
          href: v2_document_edition_internal_note_path(@edition.document, @edition),
        },
      ],
    }
  end
end
