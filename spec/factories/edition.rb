FactoryBot.define do
  factory :edition, class: "Edition" do
    details { {} }
    created_at { Time.zone.now.utc }
    updated_at { Time.zone.now.utc }
    creator { build(:user) }

    accept_risk_of_duplicate_title { nil }

    lead_organisation_id { SecureRandom.uuid }

    document_id { nil }

    scheduled_for_publication_at { nil }

    instructions_to_publishers { nil }

    sequence(:title) { |n| "Factory Title for Edition #{n}" }

    internal_change_note { "Something changed" }

    change_note { "Something changed publicly" }

    major_change { true }

    auth_bypass_id { SecureRandom.uuid }

    Schema.supported_block_types.each do |block_type|
      trait block_type.to_sym do
        after(:build) do |edition, _evaluator|
          unless edition.document_id || edition.document
            edition.document = build(:document, block_type:)
          end
        end
      end
    end

    trait :draft do
      state { :draft }
    end

    trait :draft_complete do
      state { :draft_complete }
    end

    trait :published do
      state { :published }
    end

    trait :scheduled do
      state { :scheduled }
      scheduled_for_publication_at { Time.zone.now.utc }
    end

    trait :superseded do
      state { :superseded }
    end

    trait :deleted do
      state { :deleted }
    end

    trait :awaiting_review do
      state { :awaiting_review }
    end

    trait :awaiting_factcheck do
      state { :awaiting_factcheck }
    end
  end
end
