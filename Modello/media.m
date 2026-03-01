function [meanQ] = media(Q)

imax = size(Q,1);
jmax = size(Q,2);

% mean in a 5 radius neighbours
            meanQ = Q;
            for i=5:1:(imax-4)
                for j=5:1:(jmax-4)
                    if (Q(i-4,j) ~= NaN) && (Q(i+4,j) ~= NaN)
                        meanQ(i,j) = (Q(i-4,j) + Q(i-3,j) + Q(i-2,j) + Q(i-1,j) + Q(i,j) + Q(i+1,j) + Q(i+2,j) + Q(i+3,j) + Q(i+4,j))/9;
                    end
                    end
            end