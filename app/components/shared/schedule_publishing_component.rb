class Shared::SchedulePublishingComponent < ViewComponent::Base
  def initialize(edition:, params:, context:, back_link:, form_url:, is_rescheduling:, data_attributes: {})
    @edition = edition
    @params = params
    @context = context
    @back_link = back_link
    @form_url = form_url
    @is_rescheduling = is_rescheduling
    @data_attributes = data_attributes
  end

private

  attr_reader :is_rescheduling, :edition, :params, :context, :back_link, :form_url, :data_attributes

  def year_param
    edition.scheduled_for_publication_at&.year || params.dig("scheduled_at", "scheduled_for_publication_at(1i)")
  end

  def month_param
    edition.scheduled_for_publication_at&.month || params.dig("scheduled_at", "scheduled_for_publication_at(2i)")
  end

  def day_param
    edition.scheduled_for_publication_at&.day || params.dig("scheduled_at", "scheduled_for_publication_at(3i)")
  end

  def hour_param
    edition.scheduled_for_publication_at&.hour || params.dig("scheduled_at", "scheduled_for_publication_at(4i)")
  end

  def minute_param
    edition.scheduled_for_publication_at&.min || params.dig("scheduled_at", "scheduled_for_publication_at(5i)")
  end
end
