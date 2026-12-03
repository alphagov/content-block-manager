FactoryBot.define do
  factory :v2_edition, class: "V2::Edition" do
    sequence(:title) { |n| "V2 edition title #{n}" }

    state { :draft }

    association :document, factory: :v2_document, strategy: :build, sluggable_string: nil

    lead_organisation_id { SecureRandom.uuid }

    association :creator, factory: :user

    trait :published do
      state { :published }
    end

    trait :draft do
      state { :draft }
    end
  end
end
