class AddShouldGenerateDocumentationInfoInCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :generate_documentation_info, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :generate_documentation_info
  end
end
