class AddDigitalSignatureAdapteToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :digital_signature_adapter, :string unless column_exists?(:companies, :digital_signature_adapter)
  end

  def down
    remove_column :companies, :digital_signature_adapter if column_exists?(:companies, :digital_signature_adapter)
  end
end