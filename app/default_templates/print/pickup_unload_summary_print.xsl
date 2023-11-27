<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
    <xsl:output method="html"/>
        <xsl:template match="manifest">
            <xsl:for-each select="sub-manifests/sub-manifest">
                        <xsl:apply-templates mode="sub-manifest-for-unloaded" select="."/>
                        <xsl:apply-templates mode="shortage_lr_table" select="."/>
                        <xsl:for-each select="lr">
                            <xsl:choose>
                                <xsl:when test= "units-short &gt;= 1">
                                    <table  class="visible_table">
                                    <tr>
                                        <td style="text-align: right; width:49px;"><xsl:value-of select='invoice-number'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='consignor-city'/></td>
                                        <td style="width:49px"><xsl:value-of select='number'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='sum(lr-content/units)'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='units-unloaded'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='units-short'/></td>
                                        <td style="text-align: right; width:36px;">Unloaded</td>
                                    </tr>
                                    </table>
                                </xsl:when>
                            </xsl:choose>
                            <xsl:if test= "position() mod 10 = 0 ">
                                <p style="page-break-before: always"/>
                            </xsl:if>
                        </xsl:for-each>
                        <xsl:apply-templates mode="damaged_lr_table" select="."/>
                        <xsl:for-each select="lr">
                            <xsl:choose>
                                <xsl:when test= "units-damaged &gt;= 1">
                                    <table  class="visible_table">
                                      <tr>
                                        <td style="text-align: right; width:49px;"><xsl:value-of select='invoice-number'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='consignor-city'/></td>
                                        <td style="width:49px"><xsl:value-of select='number'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='sum(lr-content/units)'/></td>
                                        <td style="text-align: right; width:32px;"><xsl:value-of select='units-damaged'/></td>
                                        <td style="text-align: right; width:36px;"><xsl:value-of select='total-charge'/></td>
                                      </tr>
                                    </table>
                                </xsl:when>
                            </xsl:choose>
                            <xsl:if test= "position() mod 10 = 0">
                                <p style="page-break-before: always"/>
                            </xsl:if>
                        </xsl:for-each>
            <p style="page-break-before: always"/>
        </xsl:for-each>
    </xsl:template>
    <xsl:template match="*" mode="sub-manifest-for-unloaded" >
        <table class="invisible_table">
            <tr>
              <td colspan="6"><center><b>UNLOAD SUMMARY</b></center></td>
          </tr>
      </table>
      <hr style="border-top: dotted 2px;" />
      <table class="invisible_table">
        <tr>
          <td style="width:10%;"><b>Manifest :</b></td>
          <td colspan="3">
            <xsl:value-of select='../../number'/>
        </td>
        <td><b>Vehicle#:</b></td>
        <td><xsl:value-of select='../../pickup-vehicle-number'/></td>
    </tr>
    <tr>
      <td style="width:10%;"><b>Route Path:</b></td>
      <td colspan="3">
        <xsl:value-of select='../../lane'/>
      </td>
      <td></td>
      <td>:<xsl:value-of select='../../procurement-type'/></td>
    </tr>
    <tr>
      <td style="width:20%;"><b>Scheduled Arrival Date & Time :</b></td>
      <td colspan="3">
        <xsl:value-of select='../../scheduled-arrival-date'/>
    </td>
    <td><b>Broker/Vendor:</b></td>
    <td><xsl:value-of select='../../secondary-service-provider-name'/></td>
    </tr>
    <tr>
      <td style="width:20%;"><b>Actual Arrival Date & Time: </b></td>
      <td colspan="3">
        <xsl:value-of select='../../actual-arrival-date'/>
    </td>
    <td><b>Actual Unloading Date & Time</b></td>
    <td><xsl:value-of select='../../actual-arrival-date'/></td>
    </tr>
    <tr>
      <td><b>Reason:</b></td>
      <td><xsl:value-of select='../../delay-reason'/></td>
    </tr>
    <tr>
      <td style="width:20%;"><b>Challan#: </b></td>
      <td colspan="3">
        <xsl:value-of select='../../VHC'/>
      </td>
      <td style="width:20%;"><b>Challan Date: </b></td>
      <td colspan="3">
        <xsl:value-of select='../../VHC-date'/>
      </td>
    </tr>
    </table>
    <hr style="border-top: dotted 2px;" />
    <table class="invisible_table">
        <tr>
            <td style="width:20%;"><b>Recd. Condition</b></td>
            <td colspan="3">
            </td>
        </tr>
    </table>
    <hr style="border-top: dotted 2px;" />
    <table class="invisible_table">
        <tr>
          <td style="width:16%;"><b>Manifest :</b></td>
          <td colspan="3">
            <xsl:value-of select='../../number'/>
        </td>
        <td><b>To:</b></td>
        <td><xsl:value-of select='destination-code'/>, <xsl:value-of select='destination'/></td>
    </tr>
    </table>
    <hr style="border-top: dotted 2px;" />
    <table class="invisible_table">
        <tr>
          <td style="width:16%;"><b>Consignments NO's :</b></td>
          <td colspan="3">
            <xsl:for-each select="lr">
                <xsl:value-of select='number'/>,
            </xsl:for-each>
        </td>
    </tr>
    </table>
    <hr style="border-top: dotted 2px;" />
    <table class="invisible_table">
        <tr>
          <td><b>Total# of Consignments :</b></td>
          <td><xsl:value-of select="unloaded-lrs-count"/></td>
          <td><b>Total Packages: </b></td>
          <td><xsl:value-of select="unloaded-lrs-total-items"/></td>
          <td><b>Total weight(Kg): </b></td>
          <td><xsl:value-of select="unloaded-lrs-total-chargable-weight-in-kgs"/>   Kgs</td>
      </tr>
    </table>
    <style>
        table {
        width: 100%;
        margin: 0 0;
        border-collapse: collapse;
        border:1px solid #CCC;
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
    <xsl:template match="*" mode="shortage_lr_table">
        <hr style="border-top: dotted 2px;" />
        <table class="invisible_table">
            <tr>
              <td colspan="6"><b>Shortage</b></td>
          </tr>
      </table>
      <hr style="border-top: dotted 1px;" />
      <table  class="visible_table">
          <tr style="font-weight:bold;">
            <td style="width: 49px; vertical-align: middle;">Memo No</td>
            <td style="width: 32px; vertical-align: middle;">Memo From</td>
            <td style="width:49px; vertical-align: middle;">LR#</td>
            <td style="width: 32px; vertical-align: middle;">Total Units</td>
            <td style="width: 32px; vertical-align: middle;">Units Unloaded</td>
            <td style="width: 32px; vertical-align: middle;">Units Short</td>
            <td style="width: 36px; vertical-align: middle;">Status</td>
        </tr>
    </table>
    </xsl:template>
    <xsl:template match="*" mode="damaged_lr_table">
        <hr style="border-top: dotted 2px;" />
        <table class="invisible_table">
            <tr>
              <td colspan="6"><b>Damaged</b></td>
          </tr>
      </table>
      <hr style="border-top: dotted 1px;" />
      <table  class="visible_table">
          <tr style="font-weight:bold;">
            <td style="width: 49px; vertical-align: middle;">Memo No</td>
            <td style="width: 32px; vertical-align: middle;">Memo From</td>
            <td style="width:49px; vertical-align: middle;">LR#</td>
            <td style="width: 32px; vertical-align: middle;">Total Units</td>
            <td style="width: 32px; vertical-align: middle;">Units Damaged</td>
            <td style="width: 36px; vertical-align: middle;">Value</td>
        </tr>
    </table>
    </xsl:template>
</xsl:stylesheet>                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            