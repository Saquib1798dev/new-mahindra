class TagEnhancment < ActiveRecord::Migration
  def up
    unless table_exists?(:tags)
      create_table :tags do |t|
        t.integer :shipx_customer_id
        t.string :tag
        t.userstamps
        t.timestamps
      end
      add_index :tags, [:shipx_customer_id, :tag]
    end
    unless table_exists?(:tag_relationships)
      create_table :tag_relationships do |t|
        t.integer :taggable_id 
        t.string :taggable_type, limit: 50
        t.integer :tag_id
        t.userstamps
        t.timestamps
      end
    end
  end

  def down
    drop_table :tags if table_exists?(:tags)
    drop_table :tag_relationships if table_exists?(:tag_relationships)
  end
end
