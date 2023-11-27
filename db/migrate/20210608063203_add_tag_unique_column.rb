class AddTagUniqueColumn < ActiveRecord::Migration
  def up
    add_column :tags, :tag_unique, :string unless column_exists?(:tags, :tag_unique)
  end

  def down
    remove_column :tags, :tag_unique if column_exists?(:tags, :tag_unique)
  end
end
