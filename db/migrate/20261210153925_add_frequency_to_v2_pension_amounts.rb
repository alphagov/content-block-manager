class AddFrequencyToV2PensionAmounts < ActiveRecord::Migration[8.1]
  def change
    add_column :v2_pension_amounts, :frequency, :string, null: false # rubocop:disable Rails/NotNullColumn
  end
end
