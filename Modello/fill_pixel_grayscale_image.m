function fill_pixel_grayscale_image(i,j)

% FILL_HOLES riempie il pixel vuoto con la media dei pixel vicini,
% scartando gli 0 e i 65535 (l'importante è scartare lo 0).

    global imggray
    cnt = 0;
    val = 0;

    if(imggray(i-1,j-1) > 0 && imggray(i-1,j-1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i-1,j-1);
    end
    if(imggray(i-1,j) > 0 && imggray(i-1,j) < 65535)
        cnt = cnt+1;
        val = val+imggray(i-1,j);
    end
    if(imggray(i-1,j+1) > 0 && imggray(i-1,j+1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i-1,j+1);
    end
    if(imggray(i,j-1) > 0 && imggray(i,j-1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i,j-1);
    end
    if(imggray(i,j+1) > 0 && imggray(i,j+1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i,j+1);
    end
    if(imggray(i+1,j-1) > 0 && imggray(i+1,j-1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i+1,j-1);
    end
    if(imggray(i+1,j) > 0 && imggray(i+1,j) < 65535)
        cnt = cnt+1;
        val = val+imggray(i+1,j);
    end
    if(imggray(i+1,j+1) > 0 && imggray(i+1,j+1) < 65535)
        cnt = cnt+1;
        val = val+imggray(i+1,j+1);
    end

    % Inserisco la media dei pixel vicini come valore del pixel
    val = val/cnt;
    imggray(i,j) = val;
      
end

