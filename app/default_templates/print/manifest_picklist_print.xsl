<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>

  <xsl:template match="manifest">
    <xsl:for-each select="sub-manifests/sub-manifest">
      <xsl:choose>
        <xsl:when test= "lrs-count &lt;= 10">
          <xsl:apply-templates mode="sub-manifest" select="."/>
          <xsl:apply-templates mode="lr" select="lr"/>
          <p style="text-align: right">Page 1 of 1</p>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates mode="sub-manifest" select="."/>
          <xsl:for-each select="lr">
            <xsl:sort select="number"/>
            <xsl:apply-templates mode="lr" select="."/>
            <xsl:if test= "position() mod 10 = 0 or position() = last()">
              <xsl:choose>
                <xsl:when test= "../lrs-count mod 10 &lt; 5">
                          <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 10)"/>of <xsl:value-of select="ceiling(../lrs-count div 10)"/></p>
                        </xsl:when>
                <xsl:otherwise>
                  <p style="text-align: right">Page <xsl:value-of select="round(position() div 10)"/> of <xsl:value-of select="round(../lrs-count div 10)"/></p>
                </xsl:otherwise>
              </xsl:choose>
              <xsl:if test= "position() = last() and ../../dispatch-event-description != ''">
                <p> Notes : <xsl:value-of select="../../dispatch-event-description"/></p>
              </xsl:if>
              <p style="page-break-before: always"/>
              <xsl:if test= "position() != last()">
                <xsl:apply-templates mode="sub-manifest" select="../."/>
              </xsl:if>
            </xsl:if>
          </xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
    <p style="page-break-before: always"/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*" mode="lr" >
    <table>
      <xsl:for-each select="lr-content">
        <tr>
          <td style="width:10%; vertical-align: middle;"><xsl:value-of select='../number'/></td>
          <td style="width:10%; vertical-align: middle;"><xsl:value-of select='product-name'/></td>
          <td style="width:10%; vertical-align: middle;"><xsl:value-of select='product-description'/></td>
          <td style="width:10%; vertical-align: middle;"><xsl:value-of select='units'/></td>
        </tr>
      </xsl:for-each>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="sub-manifest" >
    <table>
      <tr>
        <td colspan="3"><b> PICK LIST PRINT </b></td>
        <td style="text-align: right;">
      </td>
        <td colspan="2" style="text-align: right;"><b>Date : </b><xsl:value-of select='../../date'/></td>
      </tr>
      <tr>
        <td style="width:12%;"><b>Manifest :</b></td>
        <td colspan="3">
          <xsl:value-of select='../../number'/>:<xsl:value-of select='../../lane'/>
        </td>
        <td rowspan="2" style="vertical-align: middle; border-left: 1px solid #CCC;"> 
            <strong><center>
              <img style="width:150px; height:50px;"><xsl:attribute name="src"><xsl:value-of select='../../barcode-url'/></xsl:attribute></img><br/><xsl:value-of select='../../number'/>
            </center></strong>
        </td>
      </tr>
      <tr>
        <td><b>Status :</b></td>
        <td><xsl:value-of select='../../dispatch-event-status'/></td>
        <td><b>Manifest Date :</b></td>
        <td><xsl:value-of select='../../manifest-date'/></td>
      </tr>
    <table>

    <table>
      <tr>
        <td><b>Total# of Consignments :</b></td>
        <td style="text-align: center;"><xsl:value-of select='lrs-count'/></td>
        <td><b>Total Packages: </b></td>
        <td style="text-align: center;"><xsl:value-of select='lrs-total-items'/></td>
        <td><b>Total weight: </b></td>
        <td style="text-align: center;"><xsl:value-of select='lrs-total-weight'/>   Tonnes</td>
        <td><b>BA :</b></td>
        <td style="text-align: center;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
      </tr>
    </table>

    <table class="invisible_table">
      <tr style="font-weight:bold;">
        <td style="width:10%; vertical-align: middle;">LR#</td>
        <td style="width:10%; vertical-align: middle;">Product Name</td>
        <td style="width:10%; vertical-align: middle;">Description</td>
        <td style="width:10%; vertical-align: middle;">Units</td>
      </tr>
    </table>

    <style>

    table {
      width: 100%; 
      margin: 0 0; 
      border-collapse: collapse; 
        border:1px solid #CCC;
        font-size: 8.5pt;
    }
    tr {
        border:none;
    }
    table.visible_table{
        table-layout: fixed;
        word-wrap:break-word;
    }

    </style>
  </xsl:template>

</xsl:stylesheet>