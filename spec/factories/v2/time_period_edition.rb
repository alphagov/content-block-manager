FactoryBot.define do
  factory :v2_time_period_edition, class: "V2::TimePeriodEdition" do
    association :document, factory: :v2_document, strategy: :build, block_type: "time_period", sluggable_string: nil
    sequence(:title) { |n| "Time Period #{n}" }
    description { "A time period description" }
    lead_organisation_id { SecureRandom.uuid }
    creator { association :user }
  end

  trait :published do
    state { "published" }
  end
end
