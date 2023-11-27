<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/lr">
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
  <h3>Pick Details</h3>
  <hr/>
    <table id="consignment_table">
      <thead>
        <tr>
          <th>Product</th>
          <th>Units</th>
          <th>
            <table style='width:100%' class="invisible_table">
              <tr>
                <td class="first" style='width:35%;'>Location</td>
                <td style='width:45%;'>Inventroy Ref</td>
                <td style='width:20%; text-align:right'>Units</td>
              </tr>
            </table>
          </th>
        </tr>
      </thead>
      <xsl:for-each select="lr-contents/lr-content">
        <tr>
          <td class="first"><xsl:value-of select="product-name"/></td>
          <td><xsl:value-of select="units"/>&#160;<xsl:value-of select="unit-type"/></td>
          <td>
            <table style='width:100%' class="invisible_table">
               <xsl:for-each select="lr-pick-details/lr-pick-detail">
                 <tr>
                   <td class="first" style='width:35%;'><xsl:value-of select="location"/></td>
                   <td style='width:45%;'><xsl:value-of select="inventory-reference"/></td>
                   <td style='width:20%; text-align:right'><xsl:value-of select="units"/></td>
                 </tr>
               </xsl:for-each>
            </table>
          </td>
        </tr>
      </xsl:for-each>
    </table>
</div>
<div class="primary">
  <table class="invisible_table">
    <tr><td>Picked by:</td><td></td></tr>
    <tr><td>Date &amp; Time:</td><td></td><td></td></tr>
  </table>
  <br/>
</div>
<div class="clear"></div>
</xsl:template>
</xsl:stylesheet>
