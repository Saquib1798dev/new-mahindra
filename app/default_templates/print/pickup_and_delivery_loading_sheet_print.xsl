<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="manifest"  name="count">
  <xsl:variable name="outbound_count" select="count(sub-manifests/sub-manifest/lr[is-outbound='true'])" />
  <xsl:for-each select="sub-manifests/sub-manifest">
    <xsl:apply-templates mode="sub-manifest" select="."/>
    <xsl:for-each select="lr[is-outbound='true']">
        <table class="visible_table">
          <xsl:variable name="Rows"><xsl:value-of select='ceiling(number-of-packages div 30)'/></xsl:variable>
          <xsl:variable name="LrContentSize"><xsl:value-of select='number-of-packages'/></xsl:variable>
          <xsl:apply-templates mode="lr" select=".">
            <xsl:with-param name="Rows" select="$Rows"/>
            <xsl:with-param name="LrContentSize" select="$LrContentSize"/>
        </xsl:apply-templates>
        </table>
        <xsl:variable name="row"><xsl:number level="any"/></xsl:variable>
        <xsl:choose>
          <xsl:when test= "$outbound_count &lt;= 15 and ../lrs-count=$row">
            <p style="text-align: right">Page 1 of 1</p>
          </xsl:when>
          <xsl:otherwise>
            <xsl:if test= "($row mod 15 = 0 or $row = ../lrs-count) and $row &gt; 1">
              <xsl:choose>
                <xsl:when test= "outbound_count mod 15 &lt; 7">
                  <p style="text-align: right">Page<xsl:value-of select="ceiling($row div 15)"/> of <xsl:value-of select="ceiling($outbound_count div 15)"/></p>
                </xsl:when>
                <xsl:otherwise>
                  <p style="text-align: right">Page<xsl:value-of select="ceiling($row div 15)"/> of <xsl:value-of select="ceiling($outbound_count div 15)"/></p>
                </xsl:otherwise>
              </xsl:choose>
              <p style="page-break-before: always"/>
              <xsl:if test= "$row != ../lrs-count">
                <xsl:apply-templates mode="sub-manifest" select="./.."/>
              </xsl:if>
            </xsl:if>
          </xsl:otherwise>
        </xsl:choose>
    </xsl:for-each>
    <p style="page-break-before: always"/>
  </xsl:for-each>

<style>

@media print{@page {size: landscape}}

  .page
      { width: 150%;
       -webkit-transform: rotate(-90deg);
       -moz-transform:rotate(-90deg);
       filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }

  .circle_green
      {
          border: 2px solid #a1a1a1;
          padding: 5px;
          border-radius: 100%;
          margin-left: auto;
          margin-right: auto;
          width: 1%;
      }

  table {
    width: 160%;
    margin: 0 0;
    border-collapse: collapse;
    border:1px solid #CCC;
    font-size: 8.5pt;
    page-break-inside:auto;
  }
  tr {
      border:none;
      page-break-inside:avoid; page-break-after:auto;
  }
  table.visible_table{
      table-layout: fixed;
      word-wrap:break-word;
  }

</style>
</xsl:template>

<xsl:template match="*" mode="sub-manifest" >
<table>
  <tr>
    <td colspan="4"><b>LOADING SHEET</b></td>
    <td style="text-align: right;"><b>Date : </b><xsl:value-of select='../../date'/></td>
  </tr>
  <tr>
    <td style="width:10%;"><b>Manifest :</b></td>
    <td colspan="3">
      <xsl:value-of select='display-number'/>:<xsl:value-of select='../../lane'/>
    </td>
    <td rowspan="3" style="vertical-align: middle; border-left: 1px solid #CCC;">
      <strong><center>
              <img><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/>
              <xsl:value-of select='../../number'/>
      </center></strong>
    </td>
  </tr>
  <tr>
    <td><b>Status :</b></td>
    <td><xsl:value-of select='../../dispatch-event-status'/></td>
    <td><b>Manifest Date :</b></td>
    <td style="width:17%;"><xsl:value-of select='../../manifest-date'/></td>
  </tr>
  <tr>
    <td><b>Origin :</b></td>
    <td><xsl:value-of select='origin-code'/>, <xsl:value-of select='origin'/></td>
    <td><b>Vehicle# :</b></td>
    <td><xsl:value-of select='../../pickup-vehicle-number'/></td>
  </tr>
</table>
<table>
  <tr>
    <td style="width:20%;"><b>Total# of Consignments :</b></td>
    <td><xsl:value-of select="count(lr[is-outbound='true'])"/></td>
    <td style="width:10%;"><b>Total Packages: </b></td>
    <td><xsl:value-of select="sum(lr[is-outbound='true']/number-of-packages)"/></td>
    <td style="width:10%;"><b>Total weight: </b></td>
    <td><xsl:value-of select="sum(lr[is-outbound='true']/weight)"/>   Kgs</td>
    <td style="width:10%;"><b>Volumetric weight: </b></td>
    <td><xsl:value-of select="sum(lr[is-outbound='true']/volumetric-weight-in-kgs)"/>   Kgs</td>
    <td style="width:5%;"><b>BA :</b></td>
    <td style="width:30%;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
  </tr>
</table>
<table class="visible_table">
  <tr style="font-weight:bold;">
    <td style="width:10%; vertical-align: middle;">LR#</td>
    <td style="width:5%; vertical-align: middle;">Weight in (Kgs)</td>
    <td style="width:5%; vertical-align: middle;">Billable Weight in (Kgs)</td>
    <td style="width:5%; vertical-align: middle;"># Boxs</td>
    <xsl:for-each select="(//node())[30 >= position()]">
      <td style="vertical-align: middle;"><xsl:value-of select="position()"/></td>
    </xsl:for-each>
  </tr>
</table>
</xsl:template>
<xsl:template match="*" mode="lr" name="lr">
  <xsl:param name="Rows"/>
  <xsl:param name="LrContentSize"/>
  <xsl:choose>
    <xsl:when test="$Rows &gt; 0 and $LrContentSize &gt; 0">
      <tr>
        <td style="width:10%;"><xsl:value-of select="number"/></td>
        <td style="width:5%; vertical-align: middle;"><xsl:value-of select='weight-in-kgs'/></td>
        <td style="width:5%; vertical-align: middle;"><xsl:value-of select='volumetric-weight-in-kgs'/></td>
        <td style="width:5%; vertical-align: middle;"><xsl:value-of select='number-of-packages'/></td>
        <xsl:apply-templates mode="circle" select=".">
          <xsl:with-param name="LrContentSize" select="$LrContentSize"/>
        </xsl:apply-templates>
      </tr>
      <xsl:call-template name="lr">
        <xsl:with-param name="Rows" select="$Rows - 1"/>
        <xsl:with-param name="LrContentSize" select="$LrContentSize - 30"/>
      </xsl:call-template>
    </xsl:when>
    <xsl:otherwise/>
  </xsl:choose>
</xsl:template>


<xsl:template match="*" mode="circle">
  <xsl:param name="LrContentSize"/>
  <xsl:for-each select="(//node())[30 >= position()]">
    <xsl:choose>
      <xsl:when test= "position() &lt;= $LrContentSize">
        <td><div class="circle_green"></div></td>
      </xsl:when>
      <xsl:otherwise><td></td></xsl:otherwise>
    </xsl:choose>
  </xsl:for-each>
</xsl:template>
</xsl:stylesheet>
