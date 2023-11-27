class CreateCtDocuments < ActiveRecord::Migration
  def change
    create_table :ct_documents do |t|
      t.integer :operator_id

      t.timestamps
    end
  end
end
