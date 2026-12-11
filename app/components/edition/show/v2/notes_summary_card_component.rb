class Edition::Show::V2::NotesSummaryCardComponent < Document::Index::V2::SummaryCardComponent
  def initialize(edition:)
    @edition = edition
    @document = edition.document
  end

private

  attr_reader :edition

  def title
    "Notes"
  end

  def rows
    edition.major_change ? [internal_change_note_item, major_change_item, external_change_note_item] : [internal_change_note_item, major_change_item]
  end

  def internal_change_note_item
    {
      key: "Internal note",
      value: edition.internal_change_note.presence || "None",
      actions: [
        {
          label: "Edit",
          href: v2_document_edition_internal_note_path(@document, @edition),
        },
      ],
    }
  end

  def major_change_item
    {
      key: "Do you need to tell users the content has changed?",
      value: edition.major_change ? "Yes" : "No",
      actions: [
        {
          href: v2_document_edition_change_note_path(@document, @edition),
          label: "Edit",
        },
      ],
    }
  end

  def external_change_note_item
    {
      key: "Public change note",
      value: edition.change_note,
      actions:
        [
          {
            href: v2_document_edition_change_note_path(@document, @edition),
            label: "Edit",
          },
        ],
    }
  end
end
