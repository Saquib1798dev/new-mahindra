<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="eventable">
<html>
  <head>
    <style type="text/css">
      html, body
      {
        font-family: Arial, sans-serif;
        font-size: 11.0pt;
        color: #585B5C;
      }a
      .table, td, th 
      {
        font-family: Arial, sans-serif;
        font-size: 10.0pt;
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
  <body>
    <p>
      <p><strong>Dear Customer,</strong></p>
      <p><strong>We are pleased to inform you of the following delivery details of your order.</strong></p>
      <table class="tableBorder" cellpadding="5" cellspacing="0" border="0">
        <tr style="text-align: left">
          <th  class="tdBorder">Consignment Type</td>
          <td class="tdBorder"><b> <xsl:value-of select="consignment-type"/></b></td>
        </tr>
        <tr style="text-align: left">
          <th  class="tdBorder">Consignment Information</td>
          <td class="tdBorder"></td>
        </tr>
        <tr style="text-align: left">
          <th  class="tdBorder"> Docke Number</td>
          <td class="tdBorder"><b> <xsl:value-of select="number"/></b></td>
        </tr>
        <tr style="text-align: left">
         <th class="tdBorder">Invoice Number</td>
          <td class="tdBorder"><b> <xsl:value-of select="invoice-number"/></b></td>
        </tr>
        <tr style="text-align: left">
          <th class="tdBorder">Ready for pickup date  </td>
          <td class="tdBorder"><b> <xsl:value-of select="ready-for-pickup-at"/></b></td>
        </tr>
        <tr style="text-align: left">
          <th class="tdBorder">Consignee Name</td>
          <td class="tdBorder"><b> <xsl:value-of select="consignee-display-name"/></b></td>
        </tr>
        <tr style="text-align: left">
          <th class="tdBorder">Consignor Name</td>
          <td class="tdBorder"><b> <xsl:value-of select="consignor-display-name"/></b></td>
        </tr>
<!--        <tr style="text-align: left">
          <th class="tdBorder">Product Description</td>
          <td class="tdBorder"><b> Quantity<b> </td>
        </tr>
        <xsl:for-each select="lr-contents/lr-content">
          <tr style="text-align: left">
            <th class="tdBorder"><xsl:value-of select="product-name"/></td>
            <td class="tdBorder"><b> <xsl:value-of select="units"/>&#160;<xsl:value-of select="unit-type"/></b></td>
          </tr>
        </xsl:for-each>
-->
          <tr style="text-align: left">
           <th class="tdBorder">Product Description</td>
            <xsl:for-each select="lr-contents/lr-content">
              <tr style="text-align: left">
                <th class="tdBorder"><xsl:value-of select="product-name"/></td>
              </tr>
            </xsl:for-each>
          </tr>

          <tr style="text-align: left">
            <td class="tdBorder"><b> Quantity<b> </td>
            <xsl:for-each select="lr-contents/lr-content">
              <tr style="text-align: left">
                <td class="tdBorder"><b> <xsl:value-of select="units"/>&#160;<xsl:value-of select="unit-type"/></b></td>
              </tr>
            </xsl:for-each>
          </tr>

	
	
	</table>
    </p>
  </body>
</html>
</xsl:template>
</xsl:stylesheet>
