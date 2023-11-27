class AddColumnForProvision < ActiveRecord::Migration
  def up
    add_column :batch_headers, :doc_number, :string, :limit => 60
    add_column :batch_headers, :ref1, :string
    add_column :batch_headers, :ref2, :string
    add_column :batch_headers, :ref3, :string
    add_column :provision_headers, :doc_date, :datetime
    add_column :provision_headers, :doc_type, :string, :limit => 40
    add_column :provision_headers, :ref1, :string
    add_column :provision_headers, :ref2, :string
    add_column :provision_headers, :ref3, :string
    add_column :companies, :revenue_provision_required, :boolean, default: false
    add_column :companies, :cost_provision_required, :boolean, default: false
  end

  def down
    remove_column :batch_headers, :doc_number
    remove_column :batch_headers, :ref1
    remove_column :batch_headers, :ref2
    remove_column :batch_headers, :ref3
    remove_column :provision_headers, :doc_date
    remove_column :provision_headers, :doc_type
    remove_column :provision_headers, :ref1
    remove_column :provision_headers, :ref2
    remove_column :provision_headers, :ref3
    remove_column :companies, :revenue_provision_required
    remove_column :companies, :cost_provision_required
  end
end
