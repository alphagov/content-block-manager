class AddIndexesToV2Documents < ActiveRecord::Migration[8.1]
  def change
    add_index :v2_documents, :content_id_alias, unique: true
    add_index :v2_documents, :embed_code, unique: true
  end
end
