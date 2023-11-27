<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="lr">
    <br/>
  <div class="page" style="font-size: 1.25em;">
    <table class="visible_table">
      <tr>
        <td style="width:20%">
          <center><img src = "{logo-small}" style="height: 50px;"></img></center>
        </td>
        <td>
          <strong><xsl:value-of select='service-provider-name'/></strong>
        </td>
      </tr>
      <tr>
        <td style="width:50%">
          <xsl:value-of select="service-provider-address-text"/>
        </td>
         <xsl:if test="invoice-number != ''">
          <td>
            <strong>PAN No.:</strong>
            <xsl:value-of select='pan-number'/>
            <br/>
            <strong>Service Tax No.:</strong>
            <xsl:value-of select="st-number"/><br/>
            <strong>CIN No.:</strong>
            <xsl:value-of select="cst-number"/>
          </td>
         </xsl:if>
      </tr>
      <tr>
        <td>
          <strong>G.C.N.No.:&#160;&#160;</strong>
          <b><xsl:value-of select="number"/></b><br/>
          <strong>Date.:&#160;&#160;</strong>
          <xsl:value-of select="created-at"/>
        </td>
        <td>
          <strong>BA code&#160;:</strong>
          <xsl:choose>
            <xsl:when test= "ftl-secondary-service-provider-code != ''"><xsl:value-of select="ftl-secondary-service-provider-code"/></xsl:when>
            <xsl:otherwise><xsl:value-of select="substring(ftl-secondary-service-provider-name,0,20)"/></xsl:otherwise>
          </xsl:choose><br/>
          <strong>From&#160;&#160;&#160;&#160;&#160;&#160;&#160;:</strong>
          <b><xsl:value-of select="consignor-city"/></b><br/>
          <strong>To&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;:</strong>
          <b><xsl:value-of select="consignee-city"/></b>
        </td>
      </tr>
    </table>
    <table class="visible_table">
      <tr>
        <td><strong>Invoice No</strong></td>
        <td><strong>Goods</strong></td>
        <td><strong>No of Pkg</strong></td>
        <td><strong>Remarks</strong></td>
      </tr>
      <tr>
        <td><xsl:value-of select='invoice-number'/>&#160;</td>
        <td>
          <xsl:for-each select="lr-contents/lr-content/product-name[not(.=preceding::*)]">
            <xsl:value-of select="."/>,&#160;
          </xsl:for-each>
        </td>
        <td><xsl:value-of select="number-of-pieces"/></td>
        <td><xsl:value-of select="ref1"/></td>
      </tr>
    </table>
    <table class="visible_table" style="height:35px">
      <tr>
        <td style="vertical-align: middle; border-color: BLACK">
          <center>
            <img style="width:320px; height:25px;">
              <xsl:attribute name="src">
                <xsl:value-of select='barcode-url'/>
              </xsl:attribute>
            </img>
          </center>
        </td>
      </tr>
    </table>
  </div>
  <p style="page-break-after: always"/><br/><br/><br/><br/><br/><br/>
  <div class="page" style="font-size: 1.25em;">
    <table class="visible_table">
      <tr>
        <td>
          <strong>Consignor Address:</strong>
        </td>
      </tr>
      <tr>
        <td style="width: 40%;">
          <xsl:value-of select="consignor-display-name" /><br/>
          <xsl:value-of select="consignor-address-line1"/>,
          <xsl:value-of select="consignor-address-line2"/>,<br/>
          <xsl:if test="consignor-address-line3 != ''">
            <xsl:value-of select="consignor-address-line3"/><br/>
          </xsl:if>
          <xsl:value-of select="consignor-city"/>,
          <xsl:value-of select="consignor-state"/>,
          <xsl:value-of select="consignor-pin"/>.
        </td>
      </tr>
      <tr>
        <td><b>Tin No:&#160;</b><xsl:value-of select="tin-consignor"/></td>
      </tr>
    </table>
  </div>
  <p style="page-break-after: always"/><br/>
  <div class="page" style="font-size: 1.25em;">
    <table class="visible_table">
      <tr>
        <td>
          <strong>Consignee Address:</strong>
        </td>
      </tr>
      <tr>
        <td style="width: 40%;">
          <xsl:value-of select="consignee-display-name" /><br/>
          <xsl:value-of select="consignee-address-line1"/>,
          <xsl:value-of select="consignee-address-line2"/>,<br/>
          <xsl:if test="consignee-address-line3 != ''">
            <xsl:value-of select="consignee-address-line3"/><br/>
          </xsl:if>
          <xsl:value-of select="consignee-city"/>,
          <xsl:value-of select="consignee-state"/>,
          <xsl:value-of select="consignee-pin"/>.
        </td>
      </tr>
      <tr>
        <td><b>Tin No:&#160;</b><xsl:value-of select="tin-consignee"/></td>
      </tr>
    </table>
  </div>
<style>
body
{
 font-size: 15px;
    -moz-transform: scale(1.05);
    -ms-transform: scale(1.025);
    -o-transform: scale(1.025);
}
@media print 
{
   @page
   {
    size: auto;
  }
}
.page {
    width: 5.3in;
    height: 3in;
}

td {
    height: 5px;
   }   
</style>
</xsl:template>
</xsl:stylesheet>