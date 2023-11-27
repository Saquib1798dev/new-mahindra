<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="manifest">
        <xsl:for-each select="sub-manifests/sub-manifest">
            <xsl:choose>
                <xsl:when test= "lrs-count &lt;= 10">
                    <xsl:apply-templates mode="sub-manifest-for-pickup" select="."/>
                    <xsl:for-each select="lr">
                      <xsl:apply-templates mode="pickup_lr" select="."/>
                    </xsl:for-each>
                    <p style="text-align: right">Page 1 of 1</p>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:apply-templates mode="sub-manifest-for-pickup" select="."/>
                    <xsl:for-each select="lr">
                        <xsl:sort select="number"/>
                        <xsl:apply-templates mode="pickup_lr" select="."/>
                        <xsl:if test= "position() mod 10 = 0 or position() = last()">
                            <xsl:choose>
                                <xsl:when test= "lrs-count mod 10 &lt; 5">
                                  <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 10)"/>of <xsl:value-of select="ceiling(lrs-count div 10)"/></p>
                                </xsl:when>
                                <xsl:otherwise>
                                    <p style="text-align: right">Page <xsl:value-of select="round(position() div 10)"/> of <xsl:value-of select="round(lrs-count div 10)"/></p>
                                </xsl:otherwise>
                            </xsl:choose>
                            <xsl:if test= "position() = last() and ../../dispatch-event-description != ''">
                                <p> Notes : <xsl:value-of select="../../dispatch-event-description"/></p>
                            </xsl:if>
                            <p style="page-break-before: always"/>
                            <xsl:if test= "position() != last()">
                                <xsl:apply-templates mode="sub-manifest-for-pickup" select="../."/>
                            </xsl:if>
                        </xsl:if>
                    </xsl:for-each>
                </xsl:otherwise>
            </xsl:choose>
        <p style="page-break-before: always"/>
        </xsl:for-each>
</xsl:template>

<xsl:template match="*" mode="sub-manifest-for-pickup" >
<table>
        <tr>
                <td colspan="3"><b>PICKUP MANIFEST</b></td>
                <td style="text-align: right;">
                        <xsl:if test="true">
                                REPRINT
                        </xsl:if>
                </td>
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
                <td><b>Destination:</b></td>
                <td><xsl:value-of select='destination-code'/>, <xsl:value-of select='destination'/></td>
                <td><b>Vehicle#:</b></td>
                <td><xsl:value-of select='../../pickup-vehicle-number'/></td>
        </tr>
</table>
<table>
    <tr>
        <td><b>Total# of Consignments :</b></td>
        <td style="text-align: center;"><xsl:value-of select="lrs-count"/></td>
        <td><b>Total Packages: </b></td>
        <td style="text-align: center;"><xsl:value-of select="lrs-total-items"/></td>
        <td><b>Total weight: </b></td>
        <td style="text-align: center;"><xsl:value-of select="lrs-total-weight"/>   Kgs</td>
        <td><b>BA :</b></td>
        <td style="text-align: center;"><xsl:value-of select='../../secondary-service-provider-name'/></td>
    </tr>
</table>
<table  class="visible_table">
    <tr style="font-weight:bold;">
        <td style="width:49px; vertical-align: middle;">LR#</td>
        <td style="width:100px; vertical-align: middle;">Consignor</td>
        <td style="width: 80px; vertical-align: middle;">Consignor Contact</td>
        <td style="width: 65px; vertical-align: middle;">Consignee</td>
        <td style="width:50px; vertical-align: middle;">Product Name</td>
        <td style="width: 32px; vertical-align: middle;">Units</td>
        <td style="width: 41px; vertical-align: middle;">Pickup date / Time</td>
        <td style="width:59px; vertical-align: middle;">Signature</td>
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

<xsl:template match="*" mode="pickup_lr">
<table  class="visible_table">
    <tr>
        <td style="width:49px"><xsl:value-of select='number'/></td>
        <td style="width:100px"><xsl:value-of select='consignor-company-name'/>,
                        <xsl:value-of select='consignor-address-line1'/><xsl:value-of select='consignor-address-line2'/><xsl:value-of select='consignor-address-line3'/>,
                        <xsl:value-of select='consignor-city'/> - <xsl:value-of select='consignor-pin'/>
                </td>
        <td style="text-align: right; width: 80px;"><xsl:value-of select='consignor-name'/> / <xsl:value-of select='consignor-phone'/></td>
        <td style="width:65px;"><xsl:value-of select='consignee-company-name'/></td>
        <td style="text-align: right; width:50px;"><xsl:value-of select='lr-content/product-name'/></td>
        <td style="text-align: right; width:32px;"><xsl:value-of select='sum(lr-content/units)'/></td>
        <td style="width:41px;"></td>
        <td style="width:59px;"></td>
    </tr>
</table>
</xsl:template>

</xsl:stylesheet>
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                

