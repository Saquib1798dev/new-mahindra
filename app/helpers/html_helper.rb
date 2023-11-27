# To change this template, choose Tools | Templates
# and open the template in the editor.

module HtmlHelper
  def table(options={},record_list=[],attrs_syms=[])
    raise Exception.new("attr_syms not passed") if attrs_syms.empty?
    
    fragment = []

    options = { :class=>"data zebra invisible_table" }.merge(options)
    
    fragment.push("<table " )
    options.each do |key,value|
      fragment.push(%{#{key.to_s}="#{value.to_s}"}, "," )
    end
    fragment.pop
    fragment.push(">")

    titles = []
    
    attrs_syms.each do |attr_sym|
      title = nil
      if attr_sym.is_a? Hash then
        title = attr_sym[:title]
        method_chain = attr_sym[:method_chain]
      elsif attr_sym.is_a? Array then
        method_chain = attr_sym
      else
        method_chain = [].push(attr_sym)
      end
      title = method_chain.last if title.nil?
      titles.push(title.to_s.humanize)
    end

    odd = true
    first_record = true
    record_list.each do |record|
      if (first_record) then
        fragment.push(thead(titles))
        first_record = false
      end

      values = []

      attrs_syms.each do |attr_sym_or_array|
        link_value = nil
        method_chain = nil
        if (attr_sym_or_array.is_a? Hash) then 
          method_chain = attr_sym_or_array[:method_chain]
          link_value = attr_sym_or_array[:link]
        elsif (attr_sym_or_array.is_a? Array) then
          method_chain = attr_sym_or_array
        else
          method_chain = [].push(attr_sym_or_array)
        end

        o = record
        method_chain.each do |sym|
          if (sym.is_a? Symbol) then
            o = o.try(sym)
          else
            o = sym.to_s
          end
        end

        if (link_value.nil?) then
          values.push(o.to_s)
        else
          method = link_value[0]
          param_syms = link_value[1]
          link_to_params = (link_value[2].nil? ? {} :link_value[2])
          raise Exception.new(":link[3] must be hash") unless link_to_params.is_a? Hash
          param_values = []
          if (param_syms == nil) then
            param_values.push(record)
          else
            param_syms.each do |param_sym|
              if (param_sym.is_a? Symbol) then
                param_values.push(record.try(param_sym))
              else
                param_values.push(param_sym)
              end
            end
          end
          values.push(link_to(o.to_s, send(method,*param_values),link_to_params))
        end
      end
      fragment.push(trecord(values,odd))
      odd = (!odd)
    end

    fragment.push("</table>").map(&:html_safe) #Safe
  end
  def thead(titles = [])
    "<tr> <th>"+  titles.join("</th><th>") + "</th></tr>"
  end

  def trecord(values = [], odd=true)
    if odd then
      class_name="odd"
    else
      class_name="even"
    end
    "<tr class=#{class_name} > <td>"+  values.join("</td><td>") + "</td></tr>"
    
  end
  
end
