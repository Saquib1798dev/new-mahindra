<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>
  <xsl:template match="/response">
    <html>
      <head>
        <style type="text/css">
          html, body
          {
            font-family: Arial, sans-serif;
            font-size: 11.0pt;
            color: #585B5C;
          }
          .table, td, th 
          {
            font-family: Arial, sans-serif;
            font-size: 10.0pt;
            padding-top: 5px;
          }
          .tableBorder {
            border: 1px solid #A3A3A3;
            border-top: 1px;
            -webkit-border-radius: 5px;
            -moz-border-radius: 5px;
            border-radius: 5px;
            -moz-box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            -webkit-box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            box-shadow: rgba(0, 0, 0, 0.25) 0 0 2px;
            color: #444;
            overflow: hidden;
          }
          .tdBorder 
          {
            border: 1px solid #C1C1C1;
            padding-left: 30px;
            padding-right: 30px;
          }
          .thHeader
          {
            background-color: #C1C1C1;
          }
          .disclaimerHeader
          {
            font-size: 10.0pt;
            font-weight: bold;
            color: #585B5C;
            text-decoration: underline;
          }
          .disclaimer
          {
            font-size: 10.0pt;
            color: #6D6F70;
            font-style:italic;
          }
        </style>
      </head>
      <body  >
        <table> <tr><td>
        <img style="width:130px" src="{service-provider-logo}"/>
        </td>
        <td style="padding-left:25px; padding-top:15px;"><b><xsl:value-of select="service_provider_name" /> </b><br/>
        <xsl:value-of select="service_provider_address" />
        </td>
        </tr>
        </table>
        <hr/>
        <center><strong>QUOTATION</strong> </center>
        <hr/>
        <table>
        <tr>
        <td colspan="2">
        To,
        </td>
        </tr>
        <tr>
        <td>&#160; &#160; &#160; <br/>
        </td>
        <td><b>
          <xsl:value-of select="shipper_name" /><br/>
          <xsl:value-of select="origin_facility/name" /> (<xsl:value-of select="origin_facility/code"/>) <br/>
          <xsl:value-of select="origin_facility/address" /><br/> <br/> 
          </b>
        </td>
        </tr>
        </table>
        <table>
        <tr>
        <td> Date:- </td>
        <td><b><xsl:value-of select="created_at" /></b></td>
        </tr>
        <tr>
        <td> Ready For Pickup Date :- </td>
        <td><b><xsl:value-of select="ready_for_pickup_at" /></b></td>
        </tr>
        <tr>
        <td>From:- </td>
        <td><b><xsl:value-of select="consignor_company_name" /><br/>
        <xsl:value-of select="origin" /> </b>
        </td>
        </tr>
        <tr>
        <td>To:- </td>
        <td><b> <xsl:value-of select="consignee_company_name" /><br/>
        <xsl:value-of select="destination"/></b>
        </td>
        </tr>
        <tr> 
        <td>Service Option:- </td>
        <td><b><xsl:value-of select="service_option"/></b></td>
        </tr>
        <tr>
        <td>Vehicle Type:- </td>
        <td><b><xsl:value-of select="type_of_truck"/></b></td>
        </tr>
        </table>
 
        <p>
          <table class="tableBorder" cellpadding="5" cellspacing="0" border="0">
            <tr class="thHeader">
              <th class="tdBorder">Charge Type</th>
              <th class="tdBorder">Charge / UOM</th>
              <th class="tdBoader">Total </th>
            </tr>
            <xsl:for-each select="charge_line_items/charge_line_item">
              <xsl:sort select="sequence"/>

              <xsl:if test="total_charge &gt; 0" >
                <tr>
                <td class="tdBorder"><xsl:value-of select="description_t"/></td>
                <td class="tdBorder"><xsl:value-of select="units"/>&#160;<xsl:if test="unit_measure !='Absolute' " >  <xsl:value-of select ="unit_measure"/> </xsl:if> X 
                <xsl:value-of  select='print_currency_code'/>
               <xsl:value-of select="format-number(unit_charge,'##,##,##,###.00')"/> </td>
                <td class="tdBorder" style="text-align:right"><xsl:value-of  select='print_currency_code'/>
                <xsl:value-of select="format-number(total_charge, '##,##,##,###.00')" /> </td>
                </tr>
              </xsl:if>
            </xsl:for-each>
            <tr>
             <td colspan="2" class="tdBorder" > <b>Total</b></td>
             <td class="tdBorder" style="text-align:right" > <b> 
             <xsl:choose>
               <xsl:when  test= "currency-code != 'Rs.'"><xsl:value-of  select='currency-code'/></xsl:when>
               <xsl:otherwise>&#8377;</xsl:otherwise>
             </xsl:choose>
             <xsl:value-of select="format-number(total, '##,##,##,###.00')" /></b></td>
             </tr>
             
          </table>
        </p>
        <span class="disclaimerHeader">Disclaimer:</span>
        <p>
          <span class="disclaimer">
            This e-mail is confidential and may also be legally privileged. If you are not the intended recipient, please notify us immediately; you should not copy, forward, disclose or use it for any purpose either partly or completely. If you have received this message in error, please delete all copies from your system and notify us immediately 
          </span>
        </p>
        <p>
          <span class="disclaimer">
            This is an auto generated mail and is being sent for information purposes only. Under no circumstances, including negligence, Any third party involved in creating, producing, delivering or managing the message, intimation, statement or report, be liable for any direct, indirect, incidental, special or consequential damages that may result from the use or inability to use such message, intimation, statement or report.
          </span>
        </p>
      </body>
    </html>
  </xsl:template>
</xsl:stylesheet>
