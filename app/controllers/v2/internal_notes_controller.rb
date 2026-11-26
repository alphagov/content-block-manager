module V2
  class InternalNotesController < BaseController
    before_action :set_edition, :set_document

    def internal_note
      render "v2/editions/workflow/internal_note"
    end

    def update_internal_note
      build_flash

      @edition.update!(internal_change_note: edition_params[:internal_change_note].presence)

      redirect_to v2_document_edition_pre_publication_review_path(@document, @edition)
    end

  private

    def build_flash
      flash[:success] = if edition_params[:internal_change_note].presence
                          I18n.t("v2.edition.internal_note.saved")
                        elsif @edition.internal_change_note.presence
                          I18n.t("v2.edition.internal_note.removed")
                        else
                          I18n.t("v2.edition.internal_note.blank")
                        end
    end
  end
end
