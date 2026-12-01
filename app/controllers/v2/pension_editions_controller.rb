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
        redirect_to v2_documents_path
      else
        render "v2/editions/new", status: :unprocessable_content
      end
    end

  private

    def block_type
      V2::Document.block_types[:pension]
    end
  end
end
