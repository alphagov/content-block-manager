module V2
  class PensionAmount < ApplicationRecord
    belongs_to :edition, class_name: "V2::PensionEdition"

    FREQUENCIES = {
      "daily" => "a day",
      "weekly" => "a week",
      "monthly" => "a month",
      "yearly" => "a year",
    }.freeze

    validates :amount, presence: true, numericality: { greater_than_or_equal_to: 0, allow_nil: true }
    validates :frequency, inclusion: { in: FREQUENCIES.keys }

    def frequency_label
      FREQUENCIES[frequency]
    end

    def amount_label
      ActiveSupport::NumberHelper.number_to_currency(amount, unit: "£")
    end
  end
end
