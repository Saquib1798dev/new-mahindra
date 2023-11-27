module CheckDigitHelper
  #### Check Didit Algorithms
  SIMPLE_MOD_7    = 'Simple MOD7'
  GATI            = 'GATI'

  class << self
    def generate(number, algo, company_id, facility_id, reference)
      case algo
      when CheckDigitHelper::SIMPLE_MOD_7 then SimpleMod7.generate(number, company_id, facility_id)
      when CheckDigitHelper::GATI then SimpleGati.generate(number, company_id, facility_id, reference)
      else nil
      end
    end

    def valid?(number, algo, company_id, facility_id, reference)
      case algo
      when CheckDigitHelper::SIMPLE_MOD_7 then SimpleMod7.valid?(number, company_id, facility_id)
      when CheckDigitHelper::GATI then SimpleGati.valid?(number, company_id, facility_id, reference)
      else false
      end
    end
  end

  class SimpleMod7
    class << self
      def generate(number, company_id, facility_id)
        return nil unless number.to_s.is_integer?
        (number.to_i % 7).to_s
      end

      def valid?(number, company_id, facility_id)
        number, check_digit = number[0..-2], number[-1]
        return false if number.blank? || check_digit.blank?
        generate(number, company_id, facility_id).to_s == check_digit.to_s
      end
    end
  end

  class SimpleGati
    class << self
      def generate(number, company_id, facility_id, reference)
        return nil unless number.to_s.is_integer?
        _odd, _even = 0, 0
        number.to_s.split('').each_with_index{|num,i| i%2==0 ? (_odd+=num.to_i) : (_even+=num.to_i) }
        ((10-((_odd+(_even*3)).to_s[-1]).to_i)+reference.to_i).to_s[-1]
      end

      def valid?(number, company_id, facility_id, reference)
        number, check_digit = number[0..-2], number[-1]
        return false if number.blank? || check_digit.blank?
        generate(number, company_id, facility_id).to_s == check_digit.to_s
      end
    end
  end
end
