module V2
  class PensionEditionsController < BaseController
    before_action :set_document, :set_edition, only: %i[edit update]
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

    def edit
      @edition = V2::PensionEdition.find(params[:id])
      @document = @edition.document

      @context = I18n.t("v2.pension_edition.edit.context")
      @title = I18n.t("v2.pension_edition.edit.title")

      render "v2/editions/edit"
    end

    def update
      @edition.assign_attributes(edition_params.except(:creator))

      if @edition.save
        if !has_associated_pension_amount
          redirect_to edit_v2_pension_document_edition_pension_amount_path(@document, @edition)
        else
          flash[:success] = I18n.t("v2.pension_edition.update.success")

          redirect_to initial_or_subsequent_edition_workflow_path
        end
      else
        @context = I18n.t("v2.pension_edition.new.context")
        @title = I18n.t("v2.pension_edition.new.title")

        render "v2/editions/edit", status: :unprocessable_content
      end
    end

    def self.final_edit_step(document, edition)
      Rails.application.routes.url_helpers.edit_v2_pension_document_edition_pension_amount_path(document, edition)
    end

  private

    def block_type
      V2::Document.block_types[:pension]
    end

    def has_associated_pension_amount
      @edition.pension_amount.present?
    end
  end
end
