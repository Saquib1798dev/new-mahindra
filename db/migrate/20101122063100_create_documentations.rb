class CreateDocumentations < ActiveRecord::Migration
  def self.up
    create_table :documentations do |t|
      t.string     :state, :limit => 40
      t.string     :movement_type, :limit => 20
      t.string     :form_numbers
      t.text       :remarks
      t.text       :rule
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :documentations
  end
end
