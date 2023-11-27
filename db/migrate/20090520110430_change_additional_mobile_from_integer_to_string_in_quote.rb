class ChangeAdditionalMobileFromIntegerToStringInQuote < ActiveRecord::Migration
  def self.up
    remove_column :quotes, :additional_mobile
    add_column    :quotes, :additional_mobile, :string, :limit => 20
  end

  def self.down
    remove_column :quotes, :additional_mobile
    add_column    :quotes, :additional_mobile, :integer
  end
end
