class AddDocumentationColumnsInQuotes < ActiveRecord::Migration
  def self.up
    add_column :requests, :documentation_remarks, :text
    add_column :requests, :documentation_ids, :text
  end

  def self.down
    remove_column :requests, :documentation_remarks
    remove_column :requests, :documentation_ids
  end
end
