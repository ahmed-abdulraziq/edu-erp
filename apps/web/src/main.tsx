import '@fontsource/ibm-plex-sans-arabic/400.css';
import '@fontsource/ibm-plex-sans-arabic/500.css';
import '@fontsource/ibm-plex-sans-arabic/600.css';
import '@fontsource/ibm-plex-sans-arabic/700.css';
import '@mantine/core/styles.css';
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router';
import { viewedSchool } from './api/client';
import { App } from './App';
import './i18n';
import { Root } from './Root';

const school = viewedSchool();

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <Root>
      <BrowserRouter basename={school && `/in/${school}`}>
        <App />
      </BrowserRouter>
    </Root>
  </StrictMode>,
);
