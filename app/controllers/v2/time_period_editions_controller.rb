module V2
  class TimePeriodEditionsController < BaseController
    before_action :set_document, :set_edition, only: %i[edit update]
    def new
      if subsequent_edition?
        set_document
        @edition = @document.latest_published_edition.dup
      else
        @edition = V2::TimePeriodEdition.new
        @edition.build_document(block_type:)
      end

      @context = I18n.t("v2.time_period_edition.new.context")
      @title = I18n.t("v2.time_period_edition.new.title")

      render "v2/editions/new"
    end

    def create
      @edition = V2::TimePeriodEdition.new(edition_params)

      if subsequent_edition?
        set_document
        @edition.document = @document
      else
        @document = @edition.build_document(block_type:)
      end

      if @edition.save
        redirect_to edit_v2_time_period_document_edition_date_range_path(
          @document,
          @edition,
        )
      else
        render "v2/editions/new", status: :unprocessable_content
      end
    end

    def show; end

    def edit
      @edition = V2::TimePeriodEdition.find(params[:id])
      @document = @edition.document

      @context = I18n.t("v2.time_period_edition.edit.context")
      @title = I18n.t("v2.time_period_edition.edit.title")

      render "v2/editions/edit"
    end

    def update
      @edition.assign_attributes(edition_params.except(:creator))

      if @edition.save
        if !has_associated_date_range
          redirect_to edit_v2_time_period_document_edition_date_range_path(@document, @edition)
        else
          flash[:success] = I18n.t("v2.time_period_edition.update.success")

          redirect_to initial_or_subsequent_edition_workflow_path
        end
      else
        @context = I18n.t("v2.time_period_edition.new.context")
        @title = I18n.t("v2.time_period_edition.new.title")

        render "v2/editions/edit", status: :unprocessable_content
      end
    end

    def self.final_edit_step(document, edition)
      Rails.application.routes.url_helpers.edit_v2_time_period_document_edition_date_range_path(document, edition)
    end

  private

    def block_type
      V2::Document.block_types[:time_period]
    end

    def has_associated_date_range
      @edition.date_range.present?
    end
  end
end
