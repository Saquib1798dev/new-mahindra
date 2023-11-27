class DropDocumentationRemarksFromRequests < ActiveRecord::Migration
  def self.up
    remove_column :requests, :documentation_remarks
  end

  def self.down
    add_column :requests, :documentation_remarks, :text
  end
end
