module V2
  class BaseController < ApplicationController
    helper_method :document_id_in_params?

    def edition_params
      params.require("edition").permit(
        :description,
        :lead_organisation_id,
        :instructions_to_publishers,
        :internal_change_note,
        :major_change,
        :change_note,
        :scheduled_for_publication_at,
        :title,
        :accept_risk_of_duplicate_title,
      ).merge(creator: current_user)
    end

    def document_id_in_params?
      params[:document_id].present?
    end

  private

    def initial_or_subsequent_edition_workflow_path
      if @document.is_new_block?
        v2_document_edition_pre_publication_review_path(@document, @edition)
      else
        v2_document_edition_internal_note_path(@document, @edition)
      end
    end

    def set_edition
      id = params[:edition_id] || params[:id]
      @edition = V2::Edition.find(id)
    end

    def set_document
      @document = V2::Document.find(params[:document_id])
    end
  end
end
