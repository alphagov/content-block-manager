module V2
  class PrePublicationReviewsController < BaseController
    before_action :set_edition, :set_document
    helper_method :page_title, :back_link

    def review
      render "v2/editions/workflow/review"
    end

    def complete_workflow
      unless params.dig(:edition, :has_checked_content)
        @check_content_error_copy = I18n.t(
          "v2.edition.pre_publication_review.errors.confirm",
        )

        return render "v2/editions/workflow/review", status: :unprocessable_content
      end

      completion = V2::WorkflowCompletionService.new(@edition, "publish").call

      redirect_to completion[:path], flash: completion[:flash]
    end

  private

    def page_title
      block_name = @edition.document.block_type.humanize.downcase
      "Review #{block_name}"
    end

    def back_link
      if @document.is_new_block?
        @edition.controller.final_edit_step(@document, @edition)
      else
        v2_document_edition_change_note_path(@document, @edition)
      end
    end
  end
end
