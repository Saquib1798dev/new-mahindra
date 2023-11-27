class AddPurposeColumnToTagRelationship < ActiveRecord::Migration
  def up
  	add_column :tag_relationships, :purpose, :string unless column_exists?(:tag_relationships, :purpose)
  end

  def down
  	remove_column :tag_relationships, :purpose if column_exists?(:tag_relationships, :purpose)
  end
end
