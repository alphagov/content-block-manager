class AddMajorChangeToEditions < ActiveRecord::Migration[8.1]
  def change
    change_table :v2_editions, bulk: true do |t|
      t.boolean :major_change
    end
  end
end
