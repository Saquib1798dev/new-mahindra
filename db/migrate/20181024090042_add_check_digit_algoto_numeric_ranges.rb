class AddCheckDigitAlgotoNumericRanges < ActiveRecord::Migration
  def up
    add_column :numeric_ranges, :check_digit_algo, :string, limit: 50 unless column_exists?(:numeric_ranges, :check_digit_algo)
    CategoryCode.create!(name: CheckDigitHelper::SIMPLE_MOD_7, category: CHECK_DIGIT_ALGO) unless CategoryCode.where(name: CheckDigitHelper::SIMPLE_MOD_7, category: CHECK_DIGIT_ALGO).exists?
  end

  def down
    remove_column :numeric_ranges, :check_digit_algo if column_exists?(:numeric_ranges, :check_digit_algo)
    CategoryCode.where(name: CheckDigitHelper::SIMPLE_MOD_7, category: CHECK_DIGIT_ALGO).map(&:destroy)
  end
end
