module V2
  class BaseController < ApplicationController
    helper_method :document_id_in_params?

    def edition_params
      params.require("edition").permit(
        :description,
        :lead_organisation_id,
        :instructions_to_publishers,
        :internal_change_note,
        :change_note,
        :scheduled_for_publication_at,
        :title,
      ).merge(creator: current_user)
    end

    def document_id_in_params?
      params[:document_id].present?
    end

  private

    def set_edition
      id = params[:edition_id] || params[:id]
      @edition = V2::Edition.find(id)
    end

    def set_document
      @document = V2::Document.find(params[:document_id])
    end
  end
end
