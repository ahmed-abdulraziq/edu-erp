# يُبنى من جذر المستودع: docker build -f services/status/Dockerfile .
# يعمل لدى المزوّد الثاني، خارج عنقود المنصة (docs/runbooks/status-page-ar.md).
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY global.json Directory.Build.props Directory.Packages.props .editorconfig ./
COPY services/status/src/ services/status/src/
RUN dotnet publish services/status/src/EduErp.Status/EduErp.Status.csproj -c Release -o /app \
    && mkdir /data

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
COPY --from=build --chown=app:app /data /data
USER app
ENV ASPNETCORE_HTTP_PORTS=8080 Status__Directory=/data
VOLUME /data
EXPOSE 8080
ENTRYPOINT ["dotnet", "EduErp.Status.dll"]
