<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="quote">
<html>

  <head>
  <style type="text/css">
      html, body
      {
          font-family: Arial, sans-serif;
          font-size: 11.0pt;
          color: #585B5C;
      }
      .table, td, th, a
      {
        font-family: Arial, sans-serif;
             font-size: 9.0pt;
      }
      .a
      {
        font-family: Arial, sans-serif;
             font-size: 9.0pt;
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
shipX.in Quote Request Summary Reports<br/><br/>

Reference: <xsl:choose>
            <xsl:when test= "quote-number != ''"><xsl:value-of select="quote-number"/></xsl:when>
            <xsl:otherwise><xsl:value-of select="quote-id"/></xsl:otherwise>
           </xsl:choose><br/>

Details: <xsl:value-of select="quote-mode" /> shipment from <xsl:value-of select="quote-origin-city" /> to <xsl:value-of select="quote-destination-city" /><br/>

<xsl:if test="quote-chargable-weight != ''">
Chargable Weight: <xsl:value-of select="quote-chargable-weight" /> <xsl:value-of select="quote-weight-measure" /><br/>
</xsl:if>

<xsl:if test="quote-consignment-contents-size != ''">
Contents: <xsl:value-of select="quote-consignment-contents-size" /> item(s)<br/>
</xsl:if>

<xsl:if test="number-of-trucks-required != ''">
No. Of vehicles requested: <xsl:value-of select="number-of-trucks-required" /><br/>
</xsl:if>

<xsl:if test="quote-vehicle-type != ''">
Vehicle Type: <xsl:value-of select="quote-vehicle-type" /><br/>
</xsl:if>

<xsl:if test="consignor-company-name != ''">
Consignor: <xsl:value-of select="consignor-company-name" />, <xsl:value-of select="origin-city" /><br/>
</xsl:if>

<xsl:if test="consignee-company-name != ''">
Consignee: <xsl:value-of select="consignee-company-name" />, <xsl:value-of select="destination-city" /><br/>
</xsl:if>

<xsl:if test="ready-for-pickup-at != ''">
Pick Up date: <xsl:value-of select="ready-for-pickup-at" /><br/>
</xsl:if>

<br/><br/>
<xsl:if test="quote-service-provider-responses/quote-service-provider-response/total &gt; 0">
  Available quote responses:<br/>
  <xsl:for-each select="quote-service-provider-responses/quote-service-provider-response">

    Option <xsl:value-of select="option-number" /> : INR <xsl:value-of select="total" /> (base charge: INR <xsl:value-of select="base-charge-per-kg" /> per KG) /  <xsl:value-of select="transit-time"/> transit<br/>
  </xsl:for-each>
</xsl:if>
<xsl:if test="total-units != ''">
Total Units: <xsl:value-of select="total-units" /><br/>
</xsl:if>
<br/>
<p>
<xsl:if test="total-units &gt; 0">

    <table class="tableBorder" cellpadding="5" cellspacing="0" border="0">
    <tr class="thHeader">
      <th class="tdBorder">Sr.No</th>
      <th class="tdBorder">Product Name</th>
      <th class="tdBorder">Product Category</th>
      <th class="tdBorder">Qty</th>
      <th class="tdBorder">UOM</th>

    </tr>
    <xsl:for-each select="lr-content">
      <tr>
        <td class="tdBorder"><xsl:value-of select="sl_no"/></td>
        <td class="tdBorder"><xsl:value-of select="product-name"/></td>
        <td class="tdBorder"><xsl:value-of select="product-category"/></td>
        <td class="tdBorder"><xsl:value-of select="product-units"/></td>
        <td class="tdBorder"><xsl:value-of select="product-uom"/></td>

      </tr>
    </xsl:for-each>
    </table>
</xsl:if>
</p>


<br/>
--<br/>
Powered by https://mycargo360.mahindralogistics.com/<br/>
</p>
</body>
</html>
</xsl:template>
</xsl:stylesheet>
