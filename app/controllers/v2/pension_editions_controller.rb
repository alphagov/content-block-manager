module V2
  class PensionEditionsController < BaseController
    def new
      @edition = V2::PensionEdition.new
      @edition.build_document(block_type:)

      @context = I18n.t("v2.pension_edition.new.context")
      @title = I18n.t("v2.pension_edition.new.title")

      render "v2/editions/new"
    end

    def create
      @edition = V2::PensionEdition.new(edition_params)
      @document = @edition.build_document(block_type:)

      if @edition.save
        redirect_to new_v2_pension_document_edition_pension_amount_path(@edition.document, @edition)
      else
        render "v2/editions/new", status: :unprocessable_content
      end
    end

    def self.final_edit_step(document, edition)
      Rails.application.routes.url_helpers.edit_v2_pension_document_edition_pension_amount_path(document, edition)
    end

  private

    def block_type
      V2::Document.block_types[:pension]
    end
  end
end
