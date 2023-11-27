<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/lr">
  <center><h3>UGC Notice Print</h3></center>
 <hr/>
<table class="invisible_table">
  <tr><td><strong>LR#</strong></td><td class="bigger_font"><strong><xsl:value-of select="number"/></strong></td></tr>
  <xsl:if test="invoice-number != ''">
    <tr><td><strong>Reference #: <xsl:value-of select='invoice-number'/></strong></td> <td></td> </tr>
  </xsl:if>
  
  <tr><td width="90"><strong>Consignor: </strong></td><td> <xsl:value-of select="consignor-display-name"/>: <xsl:value-of select="consignor-address-text"/></td></tr>
  <tr><td width="90"><strong>Consignee: </strong></td><td> <xsl:value-of select="consignee-display-name"/>: <xsl:value-of select="consignee-address-text"/></td></tr>
</table>
<div class="clear"></div>
<div>
  <hr/>
    <table id="consignment_table">
      <thead>
        <tr>
          <th>Product</th>
          <th>Units</th>
        </tr>
      </thead>
      <xsl:for-each select="lr-contents/lr-content">
        <tr>
          <td class="first"><xsl:value-of select="product-name"/></td>
          <td><xsl:value-of select="units"/>&#160;<xsl:value-of select="unit-type"/></td>
        </tr>
      </xsl:for-each>
    </table>
</div>
<div class="clear"></div>
</xsl:template>
</xsl:stylesheet>