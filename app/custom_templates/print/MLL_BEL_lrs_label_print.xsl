<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="labels">
  <xsl:for-each select="label">
    <br/><br/><br/>
    <div class="table" style="font-size: 1em;">
      <table class="invisible_table">
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;Invoice #<span style="float:right;">:</span></b></td>
          <!--td style="width:112px"><b>&#160;&#160;&#160;Invoice # :</b></td-->
          <td colspan='2'><xsl:value-of select='substring(../invoice-number, 1, 195)'/></td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;Ref # <span style="float:right;">:</span></b></td>
          <td><xsl:value-of select='substring(../ref1, 1, 17)'/></td>
          <td>&#160;<xsl:value-of select='substring(reference, 1, 17)'/></td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;Package<span style="float:right;">:</span></b></td>
          <td><span style="font-size: 25px;"><xsl:value-of select="position()" /></span> of <xsl:value-of select='count(../label)'/></td>
        </tr>
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;GCN<span style="float:right;">:</span></b></td>
          <td style="font-size: 25px;"><xsl:value-of select='substring(../number, 1, 20)'/></td>
        </tr>
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;Origin<span style="float:right;">:</span></b></td>
          <td style="width:500px;" colspan="4">
            <xsl:choose>
              <xsl:when test="../consignor-address-code != ''">
                <xsl:value-of select='../consignor-address-code'/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:value-of select='../consignor-address-name'/>
              </xsl:otherwise>
            </xsl:choose>
          </td>
        </tr>
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;Consignee <span style="float:right;">:</span></b></td>
          <td style="font-size: 16px;"><b><xsl:value-of select='../consignee-company-name'/></b></td>
        </tr>
        <tr>
          <td></td>
          <td colspan="4" style="text-align: left;font-size: 14px;">
            <xsl:if test="../consignee-address-line1 != ''">
              <xsl:value-of select="../consignee-address-line1"/>,
            </xsl:if>
            <xsl:if test="../consignee-address-line2 != ''">
              <xsl:value-of select="../consignee-address-line2"/>,
            </xsl:if>
            <xsl:if test="../consignee-address-line3 != ''">
              <xsl:value-of select="../consignee-address-line3"/>,
            </xsl:if>
            <xsl:if test="../consignee-city != ''">
              <xsl:value-of select="../consignee-city"/>,
            </xsl:if>
            <xsl:if test="../consignee-state != ''">
              <xsl:value-of select="../consignee-state"/>,
            </xsl:if>
            <xsl:if test="../consignee-pin != ''">
              <xsl:value-of select="../consignee-pin"/>.
            </xsl:if>
          </td>
        </tr>
        <tr>
          <td style="width:110px;"><b>&#160;&#160;&#160;Destination <span style="float:right;">:</span></b></td>
          <td colspan="4" style="font-size: 14px;">
            <xsl:choose>
              <xsl:when test="../serving-facility-code != ''">
                <xsl:value-of select='../serving-facility-code'/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:value-of select='../serving-facility-name'/>
              </xsl:otherwise>
            </xsl:choose>
            /<xsl:value-of select='../consignee-city'/>
          </td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td colspan="5" style="height:5%;">
            <center>
              <img style="width:200px; height:50px;"><xsl:attribute name="src"><xsl:value-of select='barcode'/></xsl:attribute></img><br/>
              <xsl:value-of select='number'/>
            </center>
          </td>
        </tr>
      </table>
    </div>
    <div class="clear"></div>
    <br/>
    <p style="page-break-after: always"/>
  </xsl:for-each>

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
.table {
    width: 4in;
    height: 3in;
    border-collapse: collapse;
}

td {
    height: 5px;
   }
tr, td, table {
    margin: 0;
    padding: 2px;
    border: 0;
}
</style>
</xsl:template>
</xsl:stylesheet>

