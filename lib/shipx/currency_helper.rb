module CurrencyHelper
  module RupeesHelper
    class << self
      # number to text convert method for currency convert
      def number_2_rupees_word(value)
      value = value.to_f.round(2)
        fraction = ((value % 1)*100).round
        f_text  = ""

        if(fraction > 0) 
            f_text = "And "+convert_rupees(fraction)+" Paise"
        end
        return convert_rupees(value)+" Rupees "+f_text+" Only"
      end

      def convert_rupees(number)
        if ((number < 0) || (number > 999999999)) 
            return "NUMBER OUT OF RANGE!"
        end
        gn = (number / 10000000).floor  # Crore
        number -= gn * 10000000
        kn = (number / 100000).floor     # lakhs
        number -= kn * 100000
        hn = (number / 1000).floor     # thousand
        number -= hn * 1000
        dn = (number / 100).floor      # Tens (deca)
        number = number % 100              # Ones
        tn=  (number / 10).floor
        one= (number % 10).floor
        res = ""

        if (gn>0)  
            res += (CurrencyHelper.first_digit_finding(gn) + " Crore")
        end
        if (kn>0) 
                res += (((res=="") ? "" : " ") + 
                CurrencyHelper.first_digit_finding(kn) + " Lakh")
        end
        if (hn>0) 
            res += (((res=="") ? "" : " ") +
                CurrencyHelper.first_digit_finding(hn) + " Thousand")
        end
        if (dn>0) 
            res += (((res=="") ? "" : " ") + 
                CurrencyHelper.first_digit_finding(dn) + " Hundred")
        end
        CurrencyHelper.display_number_in_word(one, tn, res)
      end
    end
  end
  module NonRupeeHelper
    class << self
      # number to text convert method for currency convert
      def number_2_non_rupees_word(value, currency_code, currency_subunit)
      value = value.to_f.round(2)
        fraction = ((value % 1)*100).round
        f_text  = ""

        if(fraction > 0) 
            f_text = "And "+convert_non_rupees(fraction)+" "+currency_subunit
        end
        return convert_non_rupees(value)+" "+currency_code+" "+f_text+" Only"
      end

      def convert_non_rupees(number)
        if ((number < 0) || (number > 999999999999))
            return "NUMBER OUT OF RANGE!"
        end
        gn = (number / 1000000000).floor  # Billion
        number -= gn * 1000000000
        kn = (number / 1000000).floor     # Milllion
        number -= kn * 1000000
        hn = (number / 1000).floor     # thousand
        number -= hn * 1000
        dn = (number / 100).floor      # Tens (deca)
        number = number % 100              # Ones
        tn=  (number / 10).floor
        one= (number % 10).floor
        res = ""

        if (gn>0)
            res += (first_digit_finding_for_thousands(gn) + " Billion")
        end
        if (kn>0)
                res += (((res=="") ? "" : " ") + 
                first_digit_finding_for_thousands(kn) + " Million")
        end
        if (hn>0)
            res += (((res=="") ? "" : " ") +
                first_digit_finding_for_thousands(hn) + " Thousand")
        end
        if (dn>0)
            res += (((res=="") ? "" : " ") + 
                CurrencyHelper.first_digit_finding(dn) + " Hundred")
        end
        CurrencyHelper.display_number_in_word(one, tn, res)
      end

      def first_digit_finding_for_thousands(number)
          hnd=  (number / 100).floor
          tn= ((number % 100 ).floor)
          res = ""
          return display_number_in_word_for_thousands(tn, hnd, res)
      end

      def display_number_in_word_for_thousands(tn, hnd, res)
          ones = Array["", "One", "Two", "Three", "Four", "Five", "Six","Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen","Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen","Nineteen"]
          tens = Array["", "", "Twenty", "Thirty", "Fourty", "Fifty", "Sixty","Seventy", "Eighty", "Ninety"]

            if (!(res==""))
                res += " "
            end
            if hnd > 0
              if hnd > 0
                res += ones[hnd].to_s + " Hundred "
              end
              if tn < 20
                res += ones[tn].to_s
              else
                tens_p = tn/10
                ones_p = tn%10

                res += tens[tens_p]+" "+ones[ones_p]
              end

            else
              if tn < 20
                res += ones[tn].to_s
              else
                tens_p = tn/10
                ones_p = tn%10

                res += tens[tens_p]+" "+ones[ones_p]
              end
            end

          if (res=="")
              res = "Zero"
          end
          return res
      end
    end
  end

  #Commom methods
  def self.number_to_word(value, country_currency_code, currency_subunit)
    if country_currency_code == "Rs."
      RupeesHelper.number_2_rupees_word(value)
    else
      NonRupeeHelper.number_2_non_rupees_word(value, country_currency_code, currency_subunit)
    end
  end

  def self.first_digit_finding(number)
    tn=  (number / 10).floor
    one= (number % 10).floor
    res = ""
    return display_number_in_word(one, tn, res)
  end

  def self.display_number_in_word(one, tn, res)

    ones = Array["", "One", "Two", "Three", "Four", "Five", "Six","Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen","Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen","Nineteen"]
    tens = Array["", "", "Twenty", "Thirty", "Fourty", "Fifty", "Sixty","Seventy", "Eighty", "Ninety"]

    if (tn>0 || one>0) 
      if (!(res=="")) 
          res += " "
      end
      if (tn < 2) 
          res += ones[tn * 10 + one]
      else
        res += tens[tn]
        if (one>0)  
          res += ("-" + ones[one])
        end 
      end
    end

    if (res=="")
        res = "Zero"
    end
    return res
  end

  #number to delimiter
  def number_to_delimited(number)
    left, right = number.to_s.split('.')
    left.gsub!(/(\d+?)(?=(\d\d)+(\d)(?!\d))(\.\d+)?/) do |digit_to_delimit|
      "#{digit_to_delimit}#{','}"
    end
    right.present? ? left +'.'+ right : left
  end
end