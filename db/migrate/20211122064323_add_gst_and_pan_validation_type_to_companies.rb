class AddGstAndPanValidationTypeToCompanies < ActiveRecord::Migration
  def up
    add_column "companies", "gst_pan_number_validation_type", :string, default: 'none' unless column_exists?(:companies, :gst_pan_number_validation_type)
  end

  def down
    remove_column "companies", "gst_pan_number_validation_type"
  end
end
