RSpec.describe V2::PensionAmount, type: :model do
  describe "associations" do
    it { is_expected.to belong_to(:edition).class_name("V2::PensionEdition") }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:amount) }
    it { is_expected.to validate_numericality_of(:amount).is_greater_than_or_equal_to(0).allow_nil }
    it { is_expected.to validate_inclusion_of(:frequency).in_array(V2::PensionAmount::FREQUENCIES.keys) }
  end

  describe "#frequency_label" do
    it "translates a frequency value to its UI label" do
      frequencies = {
        "daily" => "a day",
        "weekly" => "a week",
        "monthly" => "a month",
        "yearly" => "a year",
      }
      frequencies.keys.each do |value|
        pension_amount = described_class.new(amount: "", frequency: value)
        expect(pension_amount.frequency_label).to eq(frequencies[value])
      end
    end
  end

  describe "#amount_label" do
    it "formats a pension amount value with a £ prefix and 2 decimal places" do
      pension_amount = described_class.new(amount: "99", frequency: nil)
      expect(pension_amount.amount_label).to eq("£99.00")
    end
  end
end
