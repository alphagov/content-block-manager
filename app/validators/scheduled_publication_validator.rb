class ScheduledPublicationValidator < ActiveModel::Validator
  attr_reader :edition

  def validate(edition)
    if edition.scheduled_for_publication_at.blank?
      edition.errors.add("scheduled_for_publication_at", :blank)
    elsif edition.scheduled_for_publication_at < Time.zone.now
      edition.errors.add("scheduled_for_publication_at", :future_date)
    end
  end
end
