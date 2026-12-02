class BaseController < ApplicationController
  def scheduled_for_publication_at_params
    params.require(:scheduled_at).permit("scheduled_for_publication_at(1i)",
                                         "scheduled_for_publication_at(2i)",
                                         "scheduled_for_publication_at(3i)",
                                         "scheduled_for_publication_at(4i)",
                                         "scheduled_for_publication_at(5i)")
  end

  def edition_params
    params.require("edition")
          .permit(
            :lead_organisation_id,
            :creator,
            :instructions_to_publishers,
            :title,
            :internal_change_note,
            :change_note,
            :major_change,
            :accept_risk_of_duplicate_title,
            document_attributes: %w[block_type],
            details: @schema.permitted_params,
          )
          .merge!(creator: current_user)
  end
end
