module V2
  class PensionAmountsController < BaseController
    before_action :set_edition, :set_document, :set_pension_amount

    def new
      @frequency_options = frequency_select_options
    end

    def create
      if @edition.update(edition_params)
        flash[:success] = I18n.t("v2.pension_edition.create.success")

        redirect_to initial_or_subsequent_edition_workflow_path
      else
        @error_summary_errors = pension_amount_error_summary
        @frequency_options = frequency_select_options

        render :new, status: :unprocessable_content
      end
    end

    def edit
      @frequency_options = frequency_select_options
    end

    def update
      if @edition.update(edition_params)
        flash[:success] = I18n.t("v2.pension_edition.update.success")

        redirect_to initial_or_subsequent_edition_workflow_path
      else
        @error_summary_errors = pension_amount_error_summary
        @frequency_options = frequency_select_options

        render :edit, status: :unprocessable_content
      end
    end

  private

    def pension_amount_error_summary
      @pension_amount.errors.map do |error|
        {
          text: error.message,
          href: "##{error.attribute.to_s.tr('.', '_')}",
        }
      end
    end

    def edition_params
      params.require(:edition).permit(pension_amount_attributes: %i[amount frequency])
    end

    def set_pension_amount
      @pension_amount = @edition.pension_amount || @edition.build_pension_amount
    end

    def frequency_select_options
      [{ text: "Select a frequency", value: "" }] +
        PensionAmount::FREQUENCIES.map do |value, text|
          {
            text:,
            value:,
            selected: @edition.pension_amount&.frequency == value,
          }
        end
    end
  end
end
