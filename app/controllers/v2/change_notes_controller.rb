module V2
  class ChangeNotesController < BaseController
    before_action :set_edition, :set_document

    def change_note
      render "v2/editions/workflow/change_note"
    end

    def update_change_note
      @edition.assign_attributes(major_change: edition_params[:major_change])
      @edition.assign_attributes(change_note: edition_params[:change_note].presence) if @edition.major_change?
      @edition.save!(context: :update_change_note)

      redirect_to v2_document_edition_pre_publication_review_path(@document, @edition), flash: { success: I18n.t("v2.edition.change_note.saved") }
    rescue ActiveRecord::RecordInvalid
      render "v2/editions/workflow/change_note", status: :unprocessable_content
    end
  end
end
