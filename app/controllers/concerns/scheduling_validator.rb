module SchedulingValidator
  extend ActiveSupport::Concern

  def validate_scheduled_edition
    case params[:schedule_publishing]
    when "schedule"
      validate_scheduled_for_publication_at_params

      @edition.update!(scheduled_for_publication_at_params)
      if @edition.valid?(:scheduling)
        @edition.save!
      else
        raise ActiveRecord::RecordInvalid, @edition
      end
    when "now"
      @edition.update!(scheduled_for_publication_at: nil, state: "draft")
      SchedulePublishingWorker.dequeue(@edition)
    else
      @edition.errors.add(:schedule_publishing, t("activerecord.errors.models.edition.attributes.schedule_publishing.blank"))
      raise ActiveRecord::RecordInvalid, @edition
    end
  end

  def validate_scheduled_for_publication_at_params
    error_base = "activerecord.errors.models.edition.attributes.scheduled_for_publication_at"
    if scheduled_for_publication_at_params.values.all?(&:blank?)
      @edition.errors.add(:scheduled_for_publication_at, t("#{error_base}.blank"))
    elsif scheduled_for_publication_at_time_params.all?(&:blank?)
      @edition.errors.add(:scheduled_for_publication_at, t("#{error_base}.time.blank"))
    elsif scheduled_for_publication_at_date_params.all?(&:blank?)
      @edition.errors.add(:scheduled_for_publication_at, t("#{error_base}.date.blank"))
    elsif scheduled_for_publication_at_params.values.any?(&:blank?)
      @edition.errors.add(:scheduled_for_publication_at, t("#{error_base}.invalid_date"))
    end

    raise ActiveRecord::RecordInvalid, @edition if @edition.errors.any?
  end

  def scheduled_for_publication_at_time_params
    [
      scheduled_for_publication_at_params["scheduled_for_publication_at(4i)"],
      scheduled_for_publication_at_params["scheduled_for_publication_at(5i)"],
    ]
  end

  def scheduled_for_publication_at_date_params
    [
      scheduled_for_publication_at_params["scheduled_for_publication_at(1i)"],
      scheduled_for_publication_at_params["scheduled_for_publication_at(2i)"],
      scheduled_for_publication_at_params["scheduled_for_publication_at(3i)"],
    ]
  end
end
